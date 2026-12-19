import Foundation
import UIKit

/// Local-only persistence: one Codable JSON file in Application Support.
/// No account, no network, no tracking — same promise as Android.
@MainActor
final class Store: ObservableObject {
    @Published var data = AppData()

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("dawatime.json")
    }

    var photosDir: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    init() { load() }

    func load() {
        guard let raw = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode(AppData.self, from: raw) else { return }
        data = decoded
    }

    func save() {
        guard let raw = try? JSONEncoder().encode(data) else { return }
        try? raw.write(to: fileURL, options: .atomic)
    }

    private func newId() -> Int {
        defer { data.nextId += 1 }
        return data.nextId
    }

    // MARK: - Medications

    var meds: [Medication] { data.meds.filter { $0.active }.sorted { $0.name < $1.name } }
    func med(_ id: Int) -> Medication? { data.meds.first { $0.id == id } }

    @discardableResult
    func saveMed(_ med: Medication) -> Medication {
        var med = med
        if med.id > 0, let i = data.meds.firstIndex(where: { $0.id == med.id }) {
            data.meds[i] = med
        } else {
            med.id = newId()
            data.meds.append(med)
        }
        save()
        Notifications.shared.rescheduleAll(store: self)
        return med
    }

    func deleteMed(_ id: Int) {
        Notifications.shared.cancelMedication(id)
        if let photo = med(id)?.photoFile, !photo.isEmpty {
            try? FileManager.default.removeItem(at: photosDir.appendingPathComponent(photo))
        }
        data.meds.removeAll { $0.id == id }
        save()
        Notifications.shared.rescheduleAll(store: self)
    }

    // MARK: - Stock (exact editing + history, Android v5)

    @discardableResult
    func setStockLogged(medId: Int, newStock: Int, reason: String) -> Int {
        guard let i = data.meds.firstIndex(where: { $0.id == medId }) else { return 0 }
        let target = max(0, newStock)
        let delta = target - data.meds[i].stock
        data.meds[i].stock = target
        if delta != 0 {
            data.stockLog.append(StockLog(id: newId(), medId: medId, delta: delta,
                                          newStock: target, reason: reason,
                                          ts: Date().timeIntervalSince1970))
        }
        save()
        Notifications.shared.checkLowStock(store: self, medId: medId)
        return target
    }

    @discardableResult
    func adjustStock(medId: Int, delta: Int, reason: String) -> Int {
        guard let med = med(medId) else { return 0 }
        return setStockLogged(medId: medId, newStock: med.stock + delta, reason: reason)
    }

    func stockHistory(medId: Int, limit: Int = 10) -> [StockLog] {
        Array(data.stockLog.filter { $0.medId == medId }.sorted { $0.ts > $1.ts }.prefix(limit))
    }

    // MARK: - Intakes (single consistent transition, Android v4/v11 lessons)

    func intakeStatus(medId: Int, date: String, time: String) -> IntakeStatus? {
        data.intakes.first { $0.medId == medId && $0.date == date && $0.time == time }?.status
    }

    /// One row per (med, scheduled date, scheduled time). Entering .taken
    /// decrements stock once, leaving .taken restores +1, re-confirming or
    /// snoozing changes nothing. Callers MUST key on the original scheduled
    /// time, never the snooze fire time. Returns the previous status.
    @discardableResult
    func recordIntake(medId: Int, date: String, time: String, status: IntakeStatus) -> IntakeStatus? {
        guard medId > 0 else { return nil }
        let previous = intakeStatus(medId: medId, date: date, time: time)
        let delta = (previous == .taken ? 1 : 0) - (status == .taken ? 1 : 0)
        if let i = data.intakes.firstIndex(where: { $0.medId == medId && $0.date == date && $0.time == time }) {
            data.intakes[i].status = status
            data.intakes[i].ts = Date().timeIntervalSince1970
        } else {
            data.intakes.append(Intake(id: newId(), medId: medId, date: date, time: time,
                                       status: status, ts: Date().timeIntervalSince1970))
        }
        if delta != 0, let i = data.meds.firstIndex(where: { $0.id == medId }) {
            data.meds[i].stock = max(0, data.meds[i].stock + delta)
        }
        save()
        if status == .taken || status == .skipped {
            Notifications.shared.cancelIntake(medId: medId, date: date, time: time)
            Notifications.shared.checkLowStock(store: self, medId: medId)
        }
        Notifications.shared.updateBadge(store: self)
        return previous
    }

    /// Today's scheduled doses with their status, sorted by time.
    func todayDoses() -> [(med: Medication, time: String, status: IntakeStatus)] {
        doses(on: Date())
    }

    func doses(on date: Date) -> [(med: Medication, time: String, status: IntakeStatus)] {
        let iso = DayMath.iso(date)
        var result: [(Medication, String, IntakeStatus)] = []
        for med in meds where med.isOn(date) {
            for time in med.times.sorted() {
                let status = intakeStatus(medId: med.id, date: iso, time: time) ?? .pending
                result.append((med, time, status))
            }
        }
        return result.sorted { $0.1 < $1.1 }
    }

    func adherence(days: Int) -> (taken: Int, skipped: Int) {
        let from = Date().timeIntervalSince1970 - Double(days) * 86400
        var taken = 0, skipped = 0
        for intake in data.intakes where intake.ts >= from {
            if intake.status == .taken { taken += 1 }
            if intake.status == .skipped { skipped += 1 }
        }
        return (taken, skipped)
    }

    func adherenceByDay(days: Int) -> [String: (taken: Int, skipped: Int)] {
        var map: [String: (Int, Int)] = [:]
        let from = DayMath.iso(DayMath.addingDays(-(days - 1), to: Date()))
        for intake in data.intakes where intake.date >= from {
            var entry = map[intake.date] ?? (0, 0)
            if intake.status == .taken { entry.0 += 1 }
            if intake.status == .skipped { entry.1 += 1 }
            map[intake.date] = entry
        }
        return map
    }

    // MARK: - Measures / appointments / analyses

    func addMeasure(type: String, value: String, note: String) {
        data.measures.append(Measure(id: newId(), type: type, value: value, note: note,
                                     ts: Date().timeIntervalSince1970))
        save()
    }

    func deleteMeasure(_ id: Int) {
        data.measures.removeAll { $0.id == id }
        save()
    }

    @discardableResult
    func saveAppointment(_ appt: Appointment) -> Appointment {
        var appt = appt
        if appt.id > 0, let i = data.appointments.firstIndex(where: { $0.id == appt.id }) {
            data.appointments[i] = appt
        } else {
            appt.id = newId()
            data.appointments.append(appt)
        }
        save()
        Notifications.shared.rescheduleAll(store: self)
        return appt
    }

    func deleteAppointment(_ id: Int) {
        Notifications.shared.cancelAppointment(id)
        data.appointments.removeAll { $0.id == id }
        save()
    }

    @discardableResult
    func saveAnalysis(_ analysis: Analysis) -> Analysis {
        var analysis = analysis
        if analysis.id > 0, let i = data.analyses.firstIndex(where: { $0.id == analysis.id }) {
            data.analyses[i] = analysis
        } else {
            analysis.id = newId()
            data.analyses.append(analysis)
        }
        save()
        Notifications.shared.rescheduleAll(store: self)
        return analysis
    }

    func deleteAnalysis(_ id: Int) {
        Notifications.shared.cancelAnalysis(id)
        data.analyses.removeAll { $0.id == id }
        save()
    }

    func nextAnalysis(withinDays: Int) -> Analysis? {
        data.analyses
            .filter { !$0.done && $0.daysLeft >= 0 && $0.daysLeft <= withinDays }
            .min { $0.daysLeft < $1.daysLeft }
    }

    // MARK: - Photos

    func savePhoto(_ image: UIImage, medId: Int) -> String {
        let maxSide: CGFloat = 1024
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        let name = "med-\(medId)-\(Int(Date().timeIntervalSince1970)).jpg"
        if let jpeg = resized.jpegData(compressionQuality: 0.85) {
            try? jpeg.write(to: photosDir.appendingPathComponent(name))
        }
        return name
    }

    func photoImage(_ med: Medication) -> UIImage? {
        guard !med.photoFile.isEmpty else { return nil }
        return UIImage(contentsOfFile: photosDir.appendingPathComponent(med.photoFile).path)
    }

    // MARK: - Settings / reset

    func updateSettings(_ mutate: (inout AppSettings) -> Void) {
        mutate(&data.settings)
        save()
        Notifications.shared.rescheduleAll(store: self)
    }

    func resetAll() {
        Notifications.shared.cancelEverything()
        let settings = data.settings
        data = AppData()
        data.settings = settings
        data.settings.onboarded = true
        save()
    }

    // MARK: - Report / CSV / backup (Android-compatible tables)

    func summaryReport() -> String {
        var lines: [String] = []
        let name = data.settings.profileName
        lines.append("Rapport DawaTime" + (name.isEmpty ? "" : " — \(name)"))
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.dateFormat = "EEEE d MMMM yyyy"
        lines.append(formatter.string(from: Date()))
        lines.append("\nMÉDICAMENTS")
        for med in meds {
            lines.append("• \(med.name) \(med.dosage) (\(med.form)) — \(med.times.joined(separator: ", ")) — stock \(med.stock)")
        }
        let a7 = adherence(days: 7), a30 = adherence(days: 30)
        func pct(_ a: (taken: Int, skipped: Int)) -> String {
            let total = a.taken + a.skipped
            return total == 0 ? "—" : "\(Int((100.0 * Double(a.taken) / Double(total)).rounded())) %"
        }
        lines.append("\nOBSERVANCE")
        lines.append("7 jours : \(pct(a7)) (\(a7.taken) prises, \(a7.skipped) sautées)")
        lines.append("30 jours : \(pct(a30)) (\(a30.taken) prises, \(a30.skipped) sautées)")
        lines.append("\nDERNIÈRES MESURES")
        let measureFormatter = DateFormatter()
        measureFormatter.locale = Locale(identifier: "fr_FR")
        measureFormatter.dateFormat = "dd/MM HH:mm"
        for measure in data.measures.sorted(by: { $0.ts > $1.ts }).prefix(15) {
            lines.append("• \(measureFormatter.string(from: Date(timeIntervalSince1970: measure.ts))) \(measure.type) : \(measure.value) \(measure.note)")
        }
        lines.append("\nANALYSES (T7LILA)")
        for analysis in data.analyses.filter({ !$0.done }).sorted(by: { $0.date < $1.date }) {
            lines.append("• \(analysis.date)\(analysis.time.isEmpty ? "" : " \(analysis.time)") — \(analysis.name)\(analysis.fasting ? " (à jeun)" : "")")
        }
        lines.append("\nRENDEZ-VOUS")
        for appt in data.appointments.filter({ !$0.done }).sorted(by: { $0.date < $1.date }) {
            lines.append("• \(appt.date) \(appt.time) — \(appt.doctor)")
        }
        return lines.joined(separator: "\n")
    }

    func exportCSV() -> String {
        var lines = ["section;date;heure;element;detail;statut"]
        func clean(_ s: String) -> String { s.replacingOccurrences(of: ";", with: ",").replacingOccurrences(of: "\n", with: " ") }
        for intake in data.intakes.sorted(by: { $0.ts < $1.ts }) {
            let med = med(intake.medId)
            lines.append("prise;\(intake.date);\(intake.time);\(clean(med?.name ?? ""));\(clean(med?.dosage ?? ""));\(intake.status.rawValue)")
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd;HH:mm"
        for measure in data.measures.sorted(by: { $0.ts > $1.ts }) {
            lines.append("mesure;\(formatter.string(from: Date(timeIntervalSince1970: measure.ts)));\(measure.type);\(measure.value) \(clean(measure.note));")
        }
        for appt in data.appointments {
            lines.append("rendez-vous;\(appt.date);\(appt.time);\(clean(appt.doctor));\(clean(appt.questions));")
        }
        return lines.joined(separator: "\n")
    }

    /// Android-compatible backup: same root keys and table/column names as
    /// Db.exportBackupJson (photos excluded, as on Android).
    func exportBackupJSON() -> Data {
        func ms(_ seconds: Double) -> Int { Int(seconds * 1000) }
        let meds: [[String: Any]] = data.meds.map { med in
            ["id": med.id, "name": med.name, "dosage": med.dosage, "form": med.form,
             "stock": med.stock, "times": med.times.joined(separator: ","),
             "days": med.days.map(String.init).joined(separator: ","),
             "active": med.active ? 1 : 0, "notes": med.notes, "color": med.color,
             "low_stock": med.lowStock, "start_date": med.startDate, "end_date": med.endDate,
             "cycle_on": med.cycleOn, "cycle_off": med.cycleOff, "photo": ""]
        }
        let intakes: [[String: Any]] = data.intakes.map {
            ["id": $0.id, "med_id": $0.medId, "date": $0.date, "time": $0.time,
             "status": $0.status.rawValue, "ts": ms($0.ts)]
        }
        let measures: [[String: Any]] = data.measures.map {
            ["id": $0.id, "type": $0.type, "value": $0.value, "note": $0.note, "ts": ms($0.ts)]
        }
        let appointments: [[String: Any]] = data.appointments.map {
            ["id": $0.id, "doctor": $0.doctor, "date": $0.date, "time": $0.time,
             "questions": $0.questions, "location": $0.location, "done": $0.done ? 1 : 0]
        }
        let settingsRows: [[String: Any]] = [
            ["key": "onboarded", "value": data.settings.onboarded ? "1" : "0"],
            ["key": "profile_name", "value": data.settings.profileName],
            ["key": "profile_gender", "value": data.settings.gender.rawValue],
            ["key": "notifications", "value": data.settings.notifications ? "1" : "0"],
            ["key": "darija_lines", "value": data.settings.darijaLines ? "1" : "0"],
            ["key": "snooze", "value": String(data.settings.snoozeMinutes)],
            ["key": "escalation", "value": String(data.settings.escalationMinutes)]
        ]
        let stockLog: [[String: Any]] = data.stockLog.map {
            ["id": $0.id, "med_id": $0.medId, "delta": $0.delta, "new_stock": $0.newStock,
             "reason": $0.reason, "ts": ms($0.ts)]
        }
        let analyses: [[String: Any]] = data.analyses.map {
            ["id": $0.id, "name": $0.name, "date": $0.date, "time": $0.time, "place": $0.place,
             "notes": $0.notes, "fasting": $0.fasting ? 1 : 0,
             "reminder_time": $0.reminderTime, "done": $0.done ? 1 : 0]
        }
        let root: [String: Any] = [
            "app": "DawaTime", "backupVersion": 1,
            "exportedAt": ms(Date().timeIntervalSince1970),
            "note": "Photos des médicaments non incluses dans la sauvegarde.",
            "meds": meds, "intakes": intakes, "measures": measures,
            "appointments": appointments, "settings": settingsRows,
            "stock_log": stockLog, "analyses": analyses
        ]
        return (try? JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys])) ?? Data()
    }

    /// Import an Android or iOS DawaTime backup. Replaces local data.
    @discardableResult
    func importBackupJSON(_ raw: Data) -> Bool {
        guard let root = try? JSONSerialization.jsonObject(with: raw) as? [String: Any],
              root["app"] as? String == "DawaTime" else { return false }
        func rows(_ key: String) -> [[String: Any]] { root[key] as? [[String: Any]] ?? [] }
        func int(_ row: [String: Any], _ key: String) -> Int { (row[key] as? NSNumber)?.intValue ?? 0 }
        func str(_ row: [String: Any], _ key: String) -> String { row[key] as? String ?? "" }
        func seconds(_ row: [String: Any], _ key: String) -> Double {
            Double((row[key] as? NSNumber)?.int64Value ?? 0) / 1000.0
        }

        var imported = AppData()
        imported.meds = rows("meds").map { row in
            Medication(id: int(row, "id"), name: str(row, "name"), dosage: str(row, "dosage"),
                       form: str(row, "form").isEmpty ? "Comprimé" : str(row, "form"),
                       stock: int(row, "stock"),
                       times: str(row, "times").split(separator: ",").map { String($0) },
                       days: str(row, "days").split(separator: ",").compactMap { Int($0) },
                       active: int(row, "active") != 0, notes: str(row, "notes"),
                       color: int(row, "color"), lowStock: max(0, int(row, "low_stock")),
                       startDate: str(row, "start_date"), endDate: str(row, "end_date"),
                       cycleOn: int(row, "cycle_on"), cycleOff: int(row, "cycle_off"), photoFile: "")
        }
        imported.intakes = rows("intakes").map { row in
            Intake(id: int(row, "id"), medId: int(row, "med_id"), date: str(row, "date"),
                   time: str(row, "time"),
                   status: IntakeStatus(rawValue: str(row, "status")) ?? .pending,
                   ts: seconds(row, "ts"))
        }
        imported.measures = rows("measures").map {
            Measure(id: int($0, "id"), type: str($0, "type"), value: str($0, "value"),
                    note: str($0, "note"), ts: seconds($0, "ts"))
        }
        imported.appointments = rows("appointments").map {
            Appointment(id: int($0, "id"), doctor: str($0, "doctor"), date: str($0, "date"),
                        time: str($0, "time"), questions: str($0, "questions"),
                        location: str($0, "location"), done: int($0, "done") != 0)
        }
        imported.stockLog = rows("stock_log").map {
            StockLog(id: int($0, "id"), medId: int($0, "med_id"), delta: int($0, "delta"),
                     newStock: int($0, "new_stock"), reason: str($0, "reason"), ts: seconds($0, "ts"))
        }
        imported.analyses = rows("analyses").map {
            Analysis(id: int($0, "id"), name: str($0, "name"), date: str($0, "date"),
                     time: str($0, "time"), place: str($0, "place"), notes: str($0, "notes"),
                     fasting: int($0, "fasting") != 0,
                     reminderTime: str($0, "reminder_time").isEmpty ? "09:00" : str($0, "reminder_time"),
                     done: int($0, "done") != 0)
        }
        var settings = AppSettings()
        for row in rows("settings") {
            let value = str(row, "value")
            switch str(row, "key") {
            case "onboarded": settings.onboarded = value == "1"
            case "profile_name": settings.profileName = value
            case "profile_gender": settings.gender = Gender(rawValue: value) ?? .male
            case "notifications": settings.notifications = value != "0"
            case "darija_lines": settings.darijaLines = value != "0"
            case "snooze": settings.snoozeMinutes = Int(value) ?? 15
            case "escalation": settings.escalationMinutes = Int(value) ?? 30
            default: break
            }
        }
        imported.settings = settings
        let maxId = ([imported.meds.map(\.id), imported.intakes.map(\.id), imported.measures.map(\.id),
                      imported.appointments.map(\.id), imported.stockLog.map(\.id),
                      imported.analyses.map(\.id)].flatMap { $0 }.max() ?? 0)
        imported.nextId = maxId + 1
        data = imported
        save()
        Notifications.shared.rescheduleAll(store: self)
        return true
    }
}
