import Foundation
import UserNotifications
import UIKit

/// Local notifications — the iOS equivalent of Android AlarmManager.
///
/// Platform truth: iOS has no Android-style full-screen takeover and no
/// exact-alarm wake. Best possible here:
/// - time-sensitive interruption level (breaks through Focus, needs the
///   time-sensitive capability/entitlement in the target),
/// - actions Pris / Reporter / Sauter directly on the notification,
/// - badge with today's pending doses.
/// Critical alerts (sound through silent mode) need a special Apple
/// entitlement granted on request; not included.
///
/// Deterministic identifiers (Android v11 lesson): every reminder, snooze
/// and escalation is keyed on med + scheduled date + scheduled time.
/// Taken/skipped cancels pending snooze + escalations; actions re-check
/// status before recording, so a stale notification can never decrement
/// stock twice.
final class Notifications: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notifications()

    /// Set by the app so notification actions can reach the store.
    weak var store: Store?
    /// Deep-link target set when the user taps a countdown/appointment.
    var onOpenAnalyses: (() -> Void)?

    private let center = UNUserNotificationCenter.current()

    static let categoryMed = "MED_REMINDER"
    static let categoryInfo = "INFO"
    static let actionTaken = "PRIS"
    static let actionSnooze = "REPORTER"
    static let actionSkipped = "SAUTER"

    func configure(store: Store) {
        self.store = store
        center.delegate = self
        let taken = UNNotificationAction(identifier: Self.actionTaken, title: "Pris ✓", options: [])
        let snooze = UNNotificationAction(identifier: Self.actionSnooze, title: "Reporter", options: [])
        let skipped = UNNotificationAction(identifier: Self.actionSkipped, title: "Sauter", options: [.destructive])
        let medCategory = UNNotificationCategory(
            identifier: Self.categoryMed,
            actions: [taken, snooze, skipped],
            intentIdentifiers: [],
            options: [.customDismissAction])
        let infoCategory = UNNotificationCategory(
            identifier: Self.categoryInfo, actions: [], intentIdentifiers: [], options: [])
        center.setNotificationCategories([medCategory, infoCategory])
    }

    func requestAuthorization() {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func authorizationStatus(_ completion: @escaping (UNAuthorizationStatus) -> Void) {
        center.getNotificationSettings { completion($0.authorizationStatus) }
    }

    // MARK: - Identifiers

    private func reminderId(_ medId: Int, _ date: String, _ time: String) -> String { "med-\(medId)-\(date)-\(time)" }
    private func snoozeId(_ medId: Int, _ date: String, _ time: String) -> String { "snooze-\(medId)-\(date)-\(time)" }
    private func escalationId(_ step: Int, _ medId: Int, _ date: String, _ time: String) -> String {
        "esc\(step)-\(medId)-\(date)-\(time)"
    }

    func cancelIntake(medId: Int, date: String, time: String) {
        let ids = [reminderId(medId, date, time), snoozeId(medId, date, time),
                   escalationId(1, medId, date, time), escalationId(2, medId, date, time)]
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }

    func cancelMedication(_ medId: Int) {
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter {
                $0.contains("-\(medId)-") || $0 == "lowstock-\(medId)"
            }
            self.center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    func cancelAppointment(_ id: Int) {
        center.removePendingNotificationRequests(withIdentifiers: ["appt-\(id)"])
    }

    func cancelAnalysis(_ id: Int) {
        center.getPendingNotificationRequests { requests in
            let ids = requests.map(\.identifier).filter { $0.hasPrefix("analysis-\(id)-") }
            self.center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    func cancelEverything() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    // MARK: - Scheduling

    @MainActor
    func rescheduleAll(store: Store) {
        self.store = store
        center.getPendingNotificationRequests { [weak self] requests in
            guard let self else { return }
            // Keep snooze/escalation requests (they carry their own identity
            // and are cancelled on taken/skipped); rebuild everything else.
            let rebuildPrefixes = ["med-", "appt-", "analysis-", "lowstock-"]
            let stale = requests.map(\.identifier).filter { id in
                rebuildPrefixes.contains { id.hasPrefix($0) }
            }
            self.center.removePendingNotificationRequests(withIdentifiers: stale)
            Task { @MainActor in
                self.scheduleAll(store: store)
                self.updateBadge(store: store)
            }
        }
    }

    @MainActor
    private func scheduleAll(store: Store) {
        guard store.data.settings.notifications else { return }
        let settings = store.data.settings
        let now = Date()

        // Medication reminders: 7 rolling days (iOS caps pending at 64).
        var scheduled = 0
        for offset in 0..<7 {
            let day = DayMath.addingDays(offset, to: now)
            let iso = DayMath.iso(day)
            for med in store.meds where med.isOn(day) {
                for time in med.times.sorted() {
                    guard scheduled < 56,
                          let fire = DayMath.dateTime(day: iso, time: time), fire > now else { continue }
                    let status = store.intakeStatus(medId: med.id, date: iso, time: time)
                    guard status == nil || status == .pending else { continue }
                    addMedicationReminder(med: med, date: iso, time: time, fire: fire,
                                          settings: settings, store: store,
                                          identifier: reminderId(med.id, iso, time))
                    scheduled += 1
                    scheduleEscalations(med: med, date: iso, time: time, fire: fire,
                                        settings: settings, store: store)
                }
            }
        }

        // Appointment reminders, 1 hour before.
        for appt in store.data.appointments where !appt.done {
            guard let when = DayMath.dateTime(day: appt.date, time: appt.time) else { continue }
            let fire = when.addingTimeInterval(-3600)
            guard fire > now else { continue }
            let content = UNMutableNotificationContent()
            content.title = "Rendez-vous dans 1 heure"
            content.body = "\(appt.doctor) à \(appt.time)\(appt.location.isEmpty ? "" : " — \(appt.location)")"
            content.sound = .default
            content.interruptionLevel = .timeSensitive
            content.categoryIdentifier = Self.categoryInfo
            content.userInfo = ["kind": "appointment", "apptId": appt.id]
            add(identifier: "appt-\(appt.id)", content: content, fire: fire)
        }

        // T7lila countdown: daily from J-10 to the day itself.
        for analysis in store.data.analyses where !analysis.done {
            guard let analysisDay = DayMath.parse(analysis.date) else { continue }
            for daysBefore in stride(from: 10, through: 0, by: -1) {
                let day = DayMath.addingDays(-daysBefore, to: analysisDay)
                guard let fire = DayMath.dateTime(day: DayMath.iso(day), time: analysis.reminderTime),
                      fire > now else { continue }
                let content = UNMutableNotificationContent()
                if daysBefore == 0 {
                    content.title = "🧪 Lyoum nhar t7lila !"
                } else {
                    content.title = "🧪 T7lila : ba9i \(daysBefore) iyam — \(daysBefore) days to go"
                }
                var bodyParts: [String] = []
                if let line = Darija.next(.countdown, settings: settings) { bodyParts.append(line) }
                var detail = analysis.name
                if !analysis.time.isEmpty { detail += " à \(analysis.time)" }
                if !analysis.place.isEmpty { detail += " — \(analysis.place)" }
                bodyParts.append(detail)
                if analysis.fasting && daysBefore <= 1 {
                    bodyParts.append("⚠️ Matnsach, khassek tkoun sayem / à jeun")
                }
                content.body = bodyParts.joined(separator: "\n")
                content.sound = .default
                content.interruptionLevel = .timeSensitive
                content.categoryIdentifier = Self.categoryInfo
                content.userInfo = ["kind": "analysis", "analysisId": analysis.id]
                add(identifier: "analysis-\(analysis.id)-\(daysBefore)", content: content, fire: fire)
            }
        }
    }

    @MainActor
    private func scheduleEscalations(med: Medication, date: String, time: String, fire: Date,
                                     settings: AppSettings, store: Store) {
        let delay = settings.escalationMinutes
        guard delay > 0 else { return }
        for step in 1...2 {
            let when = fire.addingTimeInterval(Double(delay * step) * 60)
            guard when > Date() else { continue }
            addMedicationReminder(med: med, date: date, time: time, fire: when,
                                  settings: settings, store: store,
                                  identifier: escalationId(step, med.id, date, time),
                                  escalation: true)
        }
    }

    @MainActor
    private func addMedicationReminder(med: Medication, date: String, time: String, fire: Date,
                                       settings: AppSettings, store: Store,
                                       identifier: String, escalation: Bool = false) {
        let content = UNMutableNotificationContent()
        content.title = escalation ? "⏰ Toujours pas pris : \(med.name)" : "💊 \(med.name)"
        var bodyParts: [String] = []
        let dose = [med.dosage, med.form].filter { !$0.isEmpty }.joined(separator: " · ")
        bodyParts.append(dose.isEmpty ? "Prise de \(time)" : "\(dose) — prise de \(time)")
        if let line = Darija.nextMedication(med, settings: settings) { bodyParts.append(line) }
        content.body = bodyParts.joined(separator: "\n")
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        content.categoryIdentifier = Self.categoryMed
        content.threadIdentifier = "med-\(med.id)"
        content.userInfo = ["kind": "med", "medId": med.id, "date": date, "time": time]
        if let image = store.photoImage(med),
           let attachment = photoAttachment(image: image, medId: med.id) {
            content.attachments = [attachment]
        }
        add(identifier: identifier, content: content, fire: fire)
    }

    private func photoAttachment(image: UIImage, medId: Int) -> UNNotificationAttachment? {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("dawatime-med-\(medId).jpg")
        guard let data = image.jpegData(compressionQuality: 0.8),
              (try? data.write(to: url)) != nil else { return nil }
        return try? UNNotificationAttachment(identifier: "photo-\(medId)", url: url, options: nil)
    }

    private func add(identifier: String, content: UNMutableNotificationContent, fire: Date) {
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second], from: fire)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request) { _ in }
    }

    @MainActor
    func checkLowStock(store: Store, medId: Int) {
        guard store.data.settings.notifications,
              let med = store.med(medId), med.isLowStock else { return }
        let today = DayMath.todayISO()
        let key = "lowstock_sent_\(medId)"
        guard UserDefaults.standard.string(forKey: key) != today else { return }
        UserDefaults.standard.set(today, forKey: key)
        let content = UNMutableNotificationContent()
        content.title = "📦 Stock bas : \(med.name)"
        var body = "Il reste \(med.stock) — pense au réassort."
        if let line = Darija.next(.stock, settings: store.data.settings) {
            body += "\n" + line
        }
        content.body = body
        content.sound = .default
        content.categoryIdentifier = Self.categoryInfo
        content.userInfo = ["kind": "lowstock", "medId": medId]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        center.add(UNNotificationRequest(identifier: "lowstock-\(medId)", content: content, trigger: trigger)) { _ in }
    }

    @MainActor
    func updateBadge(store: Store) {
        let pending = store.todayDoses().filter { $0.status == .pending || $0.status == .snoozed }.count
        if #available(iOS 16.0, *) {
            center.setBadgeCount(pending) { _ in }
        } else {
            UIApplication.shared.applicationIconBadgeNumber = pending
        }
    }

    // MARK: - Delegate (actions + foreground presentation)

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .badge, .list])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        let kind = info["kind"] as? String ?? ""
        Task { @MainActor in
            defer { completionHandler() }
            guard let store = self.store else { return }
            if kind == "analysis" {
                self.onOpenAnalyses?()
                return
            }
            guard kind == "med",
                  let medId = info["medId"] as? Int,
                  let date = info["date"] as? String,
                  let time = info["time"] as? String,
                  let med = store.med(medId) else { return }

            // Stale-notification guard (v11 lesson): already resolved = no-op.
            let current = store.intakeStatus(medId: medId, date: date, time: time)
            switch response.actionIdentifier {
            case Self.actionTaken:
                guard current != .taken && current != .skipped else { return }
                let previous = store.recordIntake(medId: medId, date: date, time: time, status: .taken)
                if previous != .taken, let line = Darija.next(.praise, settings: store.data.settings) {
                    self.sendPraise(line: line, med: med)
                }
            case Self.actionSkipped:
                guard current != .taken && current != .skipped else { return }
                store.recordIntake(medId: medId, date: date, time: time, status: .skipped)
            case Self.actionSnooze:
                guard current != .taken && current != .skipped else { return }
                store.recordIntake(medId: medId, date: date, time: time, status: .snoozed)
                self.scheduleSnooze(med: med, date: date, time: time, store: store)
            default:
                break // plain tap: app opens on Aujourd'hui
            }
        }
    }

    /// In-app "Reporter" button: same snooze path as the notification action.
    @MainActor
    func snoozeFromApp(med: Medication, date: String, time: String, store: Store) {
        scheduleSnooze(med: med, date: date, time: time, store: store)
    }

    @MainActor
    private func scheduleSnooze(med: Medication, date: String, time: String, store: Store) {
        let settings = store.data.settings
        let fire = Date().addingTimeInterval(Double(settings.snoozeMinutes) * 60)
        addMedicationReminder(med: med, date: date, time: time, fire: fire,
                              settings: settings, store: store,
                              identifier: snoozeId(med.id, date, time))
        // Escalations restart after the snooze, still keyed on the original dose.
        if settings.escalationMinutes > 0 {
            for step in 1...2 {
                let when = fire.addingTimeInterval(Double(settings.escalationMinutes * step) * 60)
                addMedicationReminder(med: med, date: date, time: time, fire: when,
                                      settings: settings, store: store,
                                      identifier: escalationId(step, med.id, date, time),
                                      escalation: true)
            }
        }
    }

    private func sendPraise(line: String, med: Medication) {
        let content = UNMutableNotificationContent()
        content.title = "✅ \(med.name) — pris"
        content.body = line
        content.sound = nil
        content.categoryIdentifier = Self.categoryInfo
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        center.add(UNNotificationRequest(identifier: "praise-\(med.id)-\(Int(Date().timeIntervalSince1970))",
                                         content: content, trigger: trigger)) { _ in }
    }
}
