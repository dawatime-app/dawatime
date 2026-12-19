import SwiftUI

struct ProgressTabView: View {
    @EnvironmentObject var store: Store
    @State private var selectedDay: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 14) {
                        adherenceCard(title: "7 jours", days: 7)
                        adherenceCard(title: "30 jours", days: 30)
                    }
                    calendarCard
                    historyCard
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("Progrès")
        }
    }

    private func adherenceCard(title: String, days: Int) -> some View {
        let result = store.adherence(days: days)
        let total = result.taken + result.skipped
        let fraction = total == 0 ? 0.0 : Double(result.taken) / Double(total)
        return VStack(spacing: 8) {
            AdherenceRing(fraction: fraction, size: 84)
            Text(title).font(.headline)
            Text("\(result.taken) prises · \(result.skipped) sautées")
                .font(.caption).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .dawaCard()
    }

    private var calendarCard: some View {
        let byDay = store.adherenceByDay(days: 30)
        let days: [Date] = (0..<30).reversed().map { DayMath.addingDays(-$0, to: Date()) }
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
        return VStack(alignment: .leading, spacing: 12) {
            Label("30 derniers jours", systemImage: "calendar").font(.headline)
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(days, id: \.self) { day in
                    let iso = DayMath.iso(day)
                    let entry = byDay[iso] ?? (0, 0)
                    let color: Color = entry.0 > 0 && entry.1 == 0 ? Theme.teal
                        : entry.0 > 0 ? Theme.amber
                        : entry.1 > 0 ? Theme.coral
                        : Theme.tealSoft
                    Text("\(Calendar.current.component(.day, from: day))")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(color.opacity(entry.0 + entry.1 == 0 ? 0.6 : 0.9))
                        .foregroundStyle(entry.0 + entry.1 == 0 ? Theme.muted : .white)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 8)
                            .stroke(selectedDay == iso ? Theme.ink : Color.clear, lineWidth: 1.5))
                        .onTapGesture { selectedDay = iso }
                }
            }
            if let selectedDay {
                let entry = byDay[selectedDay] ?? (0, 0)
                Text("\(selectedDay) : \(entry.0) prise(s), \(entry.1) sautée(s)")
                    .font(.subheadline).foregroundStyle(Theme.muted)
            }
        }
        .padding(18)
        .dawaCard()
    }

    private var historyCard: some View {
        let recent = store.data.intakes.sorted { $0.ts > $1.ts }.prefix(30)
        return VStack(alignment: .leading, spacing: 10) {
            Label("Historique récent", systemImage: "clock.arrow.circlepath").font(.headline)
            if recent.isEmpty {
                Text("Aucune prise enregistrée pour le moment.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
            }
            ForEach(Array(recent)) { intake in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(store.med(intake.medId)?.name ?? "Médicament")
                            .font(.subheadline.weight(.medium))
                        Text("\(intake.date) à \(intake.time)")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(intake.status.label)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(intake.status == .taken ? Theme.teal
                                         : intake.status == .skipped ? Theme.coral : Theme.amber)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .dawaCard()
    }
}

// MARK: - Mesures

struct MeasuresView: View {
    @EnvironmentObject var store: Store
    @State private var type = "Tension"
    @State private var value = ""
    @State private var secondValue = ""
    @State private var note = ""

    private let types = ["Tension", "Glycémie", "Poids", "Température", "Symptôme", "Note"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    addCard
                    trendCard
                    historyCard
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("Mesures")
        }
    }

    private var addCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Nouvelle mesure", systemImage: "plus.circle.fill").font(.headline)
            Picker("Type", selection: $type) {
                ForEach(types, id: \.self) { Text($0) }
            }
            .pickerStyle(.segmented)
            if type == "Tension" {
                HStack {
                    TextField("Systolique", text: $value).keyboardType(.numberPad)
                    Text("/").foregroundStyle(Theme.muted)
                    TextField("Diastolique", text: $secondValue).keyboardType(.numberPad)
                    Text("mmHg").font(.caption).foregroundStyle(Theme.muted)
                }
                .textFieldStyle(.roundedBorder)
            } else {
                TextField(placeholder, text: $value)
                    .keyboardType(type == "Symptôme" || type == "Note" ? .default : .decimalPad)
                    .textFieldStyle(.roundedBorder)
            }
            TextField("Note (optionnel)", text: $note)
                .textFieldStyle(.roundedBorder)
            PrimaryButton(title: "Enregistrer", icon: "checkmark") {
                let finalValue = type == "Tension" ? "\(value)/\(secondValue)" : value
                guard !finalValue.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                store.addMeasure(type: type, value: finalValue, note: note)
                value = ""; secondValue = ""; note = ""
            }
        }
        .padding(18)
        .dawaCard()
    }

    private var placeholder: String {
        switch type {
        case "Glycémie": return "Valeur (g/L)"
        case "Poids": return "Valeur (kg)"
        case "Température": return "Valeur (°C)"
        case "Symptôme": return "Décris le symptôme"
        default: return "Valeur"
        }
    }

    private var trendCard: some View {
        let ofType = store.data.measures.filter { $0.type == type }.sorted { $0.ts > $1.ts }
        return VStack(alignment: .leading, spacing: 8) {
            Label("Tendance \(type)", systemImage: "chart.line.uptrend.xyaxis").font(.headline)
            if ofType.count >= 2 {
                Text("Dernière : \(ofType[0].value) · précédente : \(ofType[1].value)")
                    .font(.subheadline).foregroundStyle(Theme.muted)
            } else if let last = ofType.first {
                Text("Dernière : \(last.value)").font(.subheadline).foregroundStyle(Theme.muted)
            } else {
                Text("Aucune mesure de ce type pour le moment.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .dawaCard()
    }

    private var historyCard: some View {
        let measures = store.data.measures.sorted { $0.ts > $1.ts }
        let formatter: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "fr_FR")
            f.dateFormat = "dd/MM HH:mm"
            return f
        }()
        return VStack(alignment: .leading, spacing: 10) {
            Label("Historique", systemImage: "list.bullet").font(.headline)
            if measures.isEmpty {
                Text("Rien pour le moment.").font(.subheadline).foregroundStyle(Theme.muted)
            }
            ForEach(measures) { measure in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(measure.type) : \(measure.value)")
                            .font(.subheadline.weight(.medium))
                        Text("\(formatter.string(from: Date(timeIntervalSince1970: measure.ts)))\(measure.note.isEmpty ? "" : " · \(measure.note)")")
                            .font(.caption).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Button(role: .destructive) {
                        store.deleteMeasure(measure.id)
                    } label: {
                        Image(systemName: "trash").font(.caption)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .dawaCard()
    }
}
