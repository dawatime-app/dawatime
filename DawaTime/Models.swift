import Foundation

// Data model mirrored from Android v11 (Db.java):
// meds, intakes, measures, appointments, settings, stock_log, analyses.
// Integer ids are kept so JSON backups stay compatible-ish with Android.

enum Gender: String, Codable, CaseIterable {
    case male, female
    var label: String { self == .male ? "Homme" : "Femme" }
}

struct AppSettings: Codable, Equatable {
    var onboarded = false
    var profileName = ""
    var gender: Gender = .male
    var notifications = true
    var darijaLines = true
    var snoozeMinutes = 15          // 5 / 10 / 15 / 30
    var escalationMinutes = 30      // 0 = off, 15 / 30 / 60
}

struct Medication: Codable, Identifiable, Equatable {
    var id: Int
    var name: String
    var dosage: String = ""
    var form: String = "Comprimé"
    var stock: Int = 0
    var times: [String] = ["08:00"]        // "HH:mm"
    var days: [Int] = [1, 2, 3, 4, 5, 6, 7] // 1 = Monday ... 7 = Sunday
    var active = true
    var notes: String = ""
    var color: Int = 0
    var lowStock: Int = 5
    var startDate: String = ""             // yyyy-MM-dd, "" = none
    var endDate: String = ""
    var cycleOn: Int = 0                   // e.g. 21 on / 7 pause
    var cycleOff: Int = 0
    var photoFile: String = ""             // file name in Documents/Photos

    func isOn(_ date: Date) -> Bool {
        guard days.contains(DayMath.weekdayMon1(date)) else { return false }
        let ds = DayMath.iso(date)
        if !startDate.isEmpty && ds < startDate { return false }
        if !endDate.isEmpty && ds > endDate { return false }
        if cycleOn > 0 && cycleOff > 0, let start = DayMath.parse(startDate) {
            let index = DayMath.daysBetween(start, date)
            if index < 0 { return false }
            if index % (cycleOn + cycleOff) >= cycleOn { return false }
        }
        return true
    }

    var perDay: Double { Double(times.count) * Double(days.count) / 7.0 }
    var daysOfSupply: Double? { perDay > 0 ? Double(stock) / perDay : nil }
    var isLowStock: Bool { stock <= lowStock || (daysOfSupply ?? 999) < 7 }
}

enum IntakeStatus: String, Codable {
    case pending, taken, skipped, snoozed
    var label: String {
        switch self {
        case .pending: return "En attente"
        case .taken: return "Pris"
        case .skipped: return "Sauté"
        case .snoozed: return "Reporté"
        }
    }
}

struct Intake: Codable, Identifiable, Equatable {
    var id: Int
    var medId: Int
    var date: String   // yyyy-MM-dd, original scheduled date
    var time: String   // HH:mm, original scheduled time (never snooze time)
    var status: IntakeStatus
    var ts: Double     // epoch seconds of last transition
}

struct Measure: Codable, Identifiable, Equatable {
    var id: Int
    var type: String   // Tension, Glycémie, Poids, Température, Symptôme, Note
    var value: String
    var note: String = ""
    var ts: Double
}

struct Appointment: Codable, Identifiable, Equatable {
    var id: Int
    var doctor: String
    var date: String
    var time: String
    var questions: String = ""   // one question per line, prefix "✓ " when checked
    var location: String = ""
    var done = false
}

struct StockLog: Codable, Identifiable, Equatable {
    var id: Int
    var medId: Int
    var delta: Int
    var newStock: Int
    var reason: String  // Recharge / Perdu / Trouvé / Correction
    var ts: Double
}

struct Analysis: Codable, Identifiable, Equatable {
    var id: Int
    var name: String
    var date: String
    var time: String = ""
    var place: String = ""
    var notes: String = ""
    var fasting = false
    var reminderTime: String = "09:00"
    var done = false
    var daysLeft: Int { DayMath.daysUntil(date) }
}

struct AppData: Codable {
    var settings = AppSettings()
    var meds: [Medication] = []
    var intakes: [Intake] = []
    var measures: [Measure] = []
    var appointments: [Appointment] = []
    var stockLog: [StockLog] = []
    var analyses: [Analysis] = []
    var nextId = 1
}

enum DayMath {
    static let isoFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func iso(_ date: Date) -> String { isoFormatter.string(from: date) }
    static func parse(_ s: String) -> Date? { s.isEmpty ? nil : isoFormatter.date(from: s) }
    static func todayISO() -> String { iso(Date()) }

    /// 1 = Monday ... 7 = Sunday (same convention as Android Db.dow).
    static func weekdayMon1(_ date: Date) -> Int {
        let weekday = Calendar.current.component(.weekday, from: date) // 1 = Sunday
        return ((weekday + 5) % 7) + 1
    }

    static func daysBetween(_ a: Date, _ b: Date) -> Int {
        let cal = Calendar.current
        let start = cal.startOfDay(for: a)
        let end = cal.startOfDay(for: b)
        return cal.dateComponents([.day], from: start, to: end).day ?? 0
    }

    static func daysUntil(_ isoDate: String) -> Int {
        guard let date = parse(isoDate) else { return 9999 }
        return daysBetween(Date(), date)
    }

    /// Date at "HH:mm" on the given ISO day.
    static func dateTime(day isoDay: String, time: String) -> Date? {
        guard let day = parse(isoDay) else { return nil }
        let parts = time.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        return Calendar.current.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: day)
    }

    static func addingDays(_ days: Int, to date: Date) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: date) ?? date
    }
}
