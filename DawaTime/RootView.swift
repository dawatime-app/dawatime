import SwiftUI

struct RootView: View {
    @EnvironmentObject var store: Store
    @State private var tab = 0
    @State private var showDemo = false

    var body: some View {
        Group {
            if store.data.settings.onboarded {
                TabView(selection: $tab) {
                    TodayView()
                        .tabItem { Label("Aujourd'hui", systemImage: "sun.max.fill") }
                        .tag(0)
                    MedicationsView()
                        .tabItem { Label("Médicaments", systemImage: "pills.fill") }
                        .tag(1)
                    ProgressTabView()
                        .tabItem { Label("Progrès", systemImage: "chart.bar.fill") }
                        .tag(2)
                    MeasuresView()
                        .tabItem { Label("Mesures", systemImage: "heart.text.square.fill") }
                        .tag(3)
                    MoreView(showDemo: $showDemo)
                        .tabItem { Label("Plus", systemImage: "ellipsis.circle.fill") }
                        .tag(4)
                }
            } else {
                DemoView(firstUse: true) {
                    tab = 0
                }
            }
        }
        .sheet(isPresented: $showDemo) {
            DemoView(firstUse: false) { showDemo = false }
        }
        .onAppear {
            Notifications.shared.onOpenAnalyses = { tab = 4 }
        }
    }
}

// MARK: - Aujourd'hui

struct TodayView: View {
    @EnvironmentObject var store: Store
    @State private var praise: String?

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let name = store.data.settings.profileName
        let hello: String
        switch hour {
        case 5..<12: hello = "Sbah lkhir"
        case 12..<18: hello = "Bonjour"
        case 18..<23: hello = "Bonsoir"
        default: hello = "Bonne nuit"
        }
        return name.isEmpty ? hello : "\(hello), \(name)"
    }

    private var dateLine: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.dateFormat = "EEEE d MMMM"
        return formatter.string(from: Date()).capitalized
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if let analysis = store.nextAnalysis(withinDays: 10) {
                        analysisCard(analysis)
                    }
                    lowStockWarnings
                    if store.meds.isEmpty {
                        EmptyState(icon: "pills", title: "Aucun médicament",
                                   message: "Ajoute ton premier médicament dans l'onglet Médicaments, et les rappels commencent.")
                    } else if store.todayDoses().isEmpty {
                        EmptyState(icon: "checkmark", title: "Rien à prendre aujourd'hui",
                                   message: "Aucune prise programmée ce jour. Profite, batal.")
                    } else {
                        ForEach(groups, id: \.title) { group in
                            if !group.doses.isEmpty {
                                Text(group.title)
                                    .font(.headline)
                                    .foregroundStyle(Theme.ink)
                                    .padding(.top, 4)
                                ForEach(group.doses, id: \.key) { dose in
                                    doseCard(dose)
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("Aujourd'hui")
            .alert("✅ Pris", isPresented: Binding(
                get: { praise != nil },
                set: { if !$0 { praise = nil } }
            )) {
                Button("OK", role: .cancel) { praise = nil }
            } message: {
                Text(praise ?? "")
            }
        }
    }

    private var header: some View {
        let doses = store.todayDoses()
        let taken = doses.filter { $0.status == .taken }.count
        let fraction = doses.isEmpty ? 1.0 : Double(taken) / Double(doses.count)
        return HStack(spacing: 18) {
            AdherenceRing(fraction: fraction)
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting)
                    .font(.title2.bold())
                    .foregroundStyle(Theme.ink)
                Text(dateLine)
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
                Text(doses.isEmpty ? "Aucune prise aujourd'hui"
                     : "\(taken)/\(doses.count) prises confirmées")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.teal)
            }
            Spacer()
        }
        .padding(20)
        .dawaCard()
    }

    private func analysisCard(_ analysis: Analysis) -> some View {
        let days = analysis.daysLeft
        let female = store.data.settings.gender == .female
        return HStack(spacing: 14) {
            Text("🧪").font(.system(size: 30))
            VStack(alignment: .leading, spacing: 2) {
                Text(days == 0 ? "Lyoum nhar t7lila !"
                     : "T7lila : ba9i \(days) iyam — \(days) days to go")
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Text("\(analysis.name)\(analysis.fasting ? " · à jeun / sayem" : "") — \(female ? "nti 9adda azwina" : "nta 9adha batal")")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            Text(days == 0 ? "Lyoum !" : "J-\(days)")
                .font(.headline.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Theme.coral)
                .clipShape(Capsule())
        }
        .padding(18)
        .dawaCard()
    }

    @ViewBuilder
    private var lowStockWarnings: some View {
        let low = store.meds.filter { $0.isLowStock }
        if !low.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label("Stock bas", systemImage: "exclamationmark.triangle.fill")
                    .font(.headline)
                    .foregroundStyle(Theme.amber)
                ForEach(low) { med in
                    Text("• \(med.name) : reste \(med.stock)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .dawaCard()
        }
    }

    private struct DoseRow: Identifiable {
        let med: Medication
        let time: String
        let status: IntakeStatus
        var id: String { key }
        var key: String { "\(med.id)-\(time)" }
    }

    private var groups: [(title: String, doses: [DoseRow])] {
        let rows = store.todayDoses().map { DoseRow(med: $0.med, time: $0.time, status: $0.status) }
        func hour(_ row: DoseRow) -> Int { Int(row.time.prefix(2)) ?? 0 }
        return [
            ("Matin", rows.filter { (5..<12).contains(hour($0)) }),
            ("Midi", rows.filter { (12..<18).contains(hour($0)) }),
            ("Soir", rows.filter { (18..<23).contains(hour($0)) }),
            ("Nuit", rows.filter { hour($0) >= 23 || hour($0) < 5 })
        ]
    }

    private func doseCard(_ dose: DoseRow) -> some View {
        let today = DayMath.todayISO()
        let overdue = dose.status == .pending &&
            (DayMath.dateTime(day: today, time: dose.time) ?? Date()) < Date()
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                MedAvatar(med: dose.med, image: store.photoImage(dose.med))
                VStack(alignment: .leading, spacing: 2) {
                    Text(dose.med.name)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    Text([dose.med.dosage, dose.med.form].filter { !$0.isEmpty }.joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(dose.time)
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(overdue ? Theme.coral : Theme.ink)
                    Text(overdue ? "En retard" : dose.status.label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(statusColor(dose.status, overdue: overdue))
                }
            }
            HStack(spacing: 10) {
                if dose.status == .taken || dose.status == .skipped {
                    Button("Annuler") {
                        store.recordIntake(medId: dose.med.id, date: today, time: dose.time, status: .pending)
                        Notifications.shared.rescheduleAll(store: store)
                    }
                    .buttonStyle(.bordered)
                    Spacer()
                    Label(dose.status == .taken ? "Pris ✓" : "Sauté",
                          systemImage: dose.status == .taken ? "checkmark.circle.fill" : "forward.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(statusColor(dose.status, overdue: false))
                } else {
                    Button {
                        let previous = store.recordIntake(medId: dose.med.id, date: today,
                                                          time: dose.time, status: .taken)
                        if previous != .taken {
                            praise = Darija.next(.praise, settings: store.data.settings)
                        }
                    } label: {
                        Label("Pris ✓", systemImage: "checkmark")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Theme.medColor(dose.med.color))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    Button("Reporter") {
                        store.recordIntake(medId: dose.med.id, date: today, time: dose.time, status: .snoozed)
                        Notifications.shared.snoozeFromApp(med: dose.med, date: today, time: dose.time, store: store)
                    }
                    .buttonStyle(.bordered)
                    Button("Sauter") {
                        store.recordIntake(medId: dose.med.id, date: today, time: dose.time, status: .skipped)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding(18)
        .dawaCard()
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(overdue ? Theme.coral.opacity(0.5) : Color.clear, lineWidth: 1.5)
        )
    }

    private func statusColor(_ status: IntakeStatus, overdue: Bool) -> Color {
        if overdue { return Theme.coral }
        switch status {
        case .taken: return Theme.teal
        case .skipped: return Theme.muted
        case .snoozed: return Theme.amber
        case .pending: return Theme.muted
        }
    }
}
