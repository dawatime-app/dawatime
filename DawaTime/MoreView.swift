import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

struct MoreView: View {
    @Binding var showDemo: Bool
    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink { AppointmentsView() } label: {
                        Label("Rendez-vous", systemImage: "calendar.badge.clock")
                    }
                    NavigationLink { AnalysesView() } label: {
                        Label("Analyses (t7lila)", systemImage: "testtube.2")
                    }
                    NavigationLink { InventoryView() } label: {
                        Label("Inventaire", systemImage: "shippingbox.fill")
                    }
                    NavigationLink { ReportView() } label: {
                        Label("Rapport & export", systemImage: "doc.text.fill")
                    }
                    NavigationLink { SettingsView(showDemo: $showDemo) } label: {
                        Label("Paramètres", systemImage: "gearshape.fill")
                    }
                }
                Section {
                    HStack(spacing: 12) {
                        CapsuleMark(size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("DawaTime").font(.headline)
                            Text("100 % local · zéro pub · zéro tracking")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Plus")
        }
    }
}

// MARK: - Rendez-vous

struct AppointmentsView: View {
    @EnvironmentObject var store: Store
    @State private var editing: Appointment?
    @State private var creating = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if store.data.appointments.isEmpty {
                    EmptyState(icon: "calendar", title: "Aucun rendez-vous",
                               message: "Ajoute un rendez-vous et tes questions pour le médecin. Rappel 1 h avant.")
                }
                ForEach(store.data.appointments.sorted { ($0.date, $0.time) < ($1.date, $1.time) }) { appt in
                    apptCard(appt)
                }
                PrimaryButton(title: "Ajouter un rendez-vous", icon: "plus") { creating = true }
            }
            .padding(20)
        }
        .background(Theme.background)
        .navigationTitle("Rendez-vous")
        .sheet(isPresented: $creating) {
            AppointmentEditorView(appt: Appointment(id: 0, doctor: "", date: DayMath.todayISO(), time: "10:00"))
        }
        .sheet(item: $editing) { appt in
            AppointmentEditorView(appt: appt)
        }
    }

    private func apptCard(_ appt: Appointment) -> some View {
        let past = appt.date < DayMath.todayISO()
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(appt.doctor).font(.headline).foregroundStyle(Theme.ink)
                    Text("\(appt.date) à \(appt.time)\(appt.location.isEmpty ? "" : " · \(appt.location)")")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(appt.done ? "Terminé" : past ? "Passé" : "À venir")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background((appt.done ? Theme.muted : past ? Theme.amber : Theme.teal).opacity(0.15))
                    .foregroundStyle(appt.done ? Theme.muted : past ? Theme.amber : Theme.teal)
                    .clipShape(Capsule())
            }
            let questions = appt.questions.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
            ForEach(questions, id: \.self) { question in
                let checked = question.hasPrefix("✓ ")
                Button {
                    var updated = appt
                    updated.questions = questions.map { q in
                        q == question ? (checked ? String(q.dropFirst(2)) : "✓ " + q) : q
                    }.joined(separator: "\n")
                    _ = store.saveAppointment(updated)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: checked ? "checkmark.square.fill" : "square")
                            .foregroundStyle(Theme.teal)
                        Text(checked ? String(question.dropFirst(2)) : question)
                            .strikethrough(checked)
                            .foregroundStyle(Theme.ink)
                        Spacer()
                    }
                    .font(.subheadline)
                }
                .buttonStyle(.plain)
            }
            HStack {
                Button(appt.done ? "Rouvrir" : "Marquer terminé") {
                    var updated = appt
                    updated.done.toggle()
                    _ = store.saveAppointment(updated)
                }
                .buttonStyle(.bordered)
                Button("Modifier") { editing = appt }.buttonStyle(.bordered)
                Spacer()
                Button(role: .destructive) {
                    store.deleteAppointment(appt.id)
                } label: { Image(systemName: "trash") }
            }
        }
        .padding(18)
        .dawaCard()
        .opacity(appt.done ? 0.6 : 1)
    }
}

struct AppointmentEditorView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State private var draft: Appointment
    @State private var date: Date
    @State private var time: Date

    init(appt: Appointment) {
        _draft = State(initialValue: appt)
        _date = State(initialValue: DayMath.parse(appt.date) ?? Date())
        _time = State(initialValue: DayMath.dateTime(day: DayMath.todayISO(), time: appt.time) ?? Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Médecin", text: $draft.doctor)
                DatePicker("Date", selection: $date, displayedComponents: .date)
                DatePicker("Heure", selection: $time, displayedComponents: .hourAndMinute)
                TextField("Lieu", text: $draft.location)
                Section("Questions à poser (une par ligne)") {
                    TextEditor(text: $draft.questions).frame(minHeight: 110)
                }
            }
            .navigationTitle(draft.id > 0 ? "Modifier" : "Nouveau rendez-vous")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        var appt = draft
                        appt.date = DayMath.iso(date)
                        let formatter = DateFormatter()
                        formatter.locale = Locale(identifier: "en_US_POSIX")
                        formatter.dateFormat = "HH:mm"
                        appt.time = formatter.string(from: time)
                        _ = store.saveAppointment(appt)
                        dismiss()
                    }
                    .disabled(draft.doctor.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

// MARK: - Analyses (t7lila)

struct AnalysesView: View {
    @EnvironmentObject var store: Store
    @State private var editing: Analysis?
    @State private var creating = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if store.data.analyses.isEmpty {
                    EmptyState(icon: "testtube", title: "Aucune t7lila programmée",
                               message: "Ajoute une analyse : countdown J-10 et une notification chaque jour avec une ligne darija pour sourire.")
                }
                ForEach(store.data.analyses.sorted { $0.date < $1.date }) { analysis in
                    analysisCard(analysis)
                }
                PrimaryButton(title: "Ajouter une analyse", icon: "plus") { creating = true }
            }
            .padding(20)
        }
        .background(Theme.background)
        .navigationTitle("Analyses (t7lila)")
        .sheet(isPresented: $creating) {
            AnalysisEditorView(analysis: Analysis(
                id: 0, name: "T7lila dial dam",
                date: DayMath.iso(DayMath.addingDays(10, to: Date()))))
        }
        .sheet(item: $editing) { analysis in
            AnalysisEditorView(analysis: analysis)
        }
    }

    private func analysisCard(_ analysis: Analysis) -> some View {
        let days = analysis.daysLeft
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                Text("🧪").font(.system(size: 28))
                VStack(alignment: .leading, spacing: 2) {
                    Text(analysis.name).font(.headline).foregroundStyle(Theme.ink)
                    Text("\(analysis.date)\(analysis.time.isEmpty ? "" : " à \(analysis.time)")\(analysis.place.isEmpty ? "" : " · \(analysis.place)")")
                        .font(.subheadline).foregroundStyle(Theme.muted)
                    if analysis.fasting {
                        Label("À jeun / sayem", systemImage: "fork.knife")
                            .font(.caption.weight(.semibold)).foregroundStyle(Theme.amber)
                    }
                    Text("Rappel quotidien à \(analysis.reminderTime) dès J-10")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(analysis.done ? "Fait ✓" : days == 0 ? "Lyoum !" : days > 0 ? "J-\(days)" : "Passée")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(analysis.done ? Theme.muted : days <= 10 ? Theme.coral : Theme.teal)
                    .clipShape(Capsule())
            }
            if !analysis.notes.isEmpty {
                Text(analysis.notes).font(.subheadline).foregroundStyle(Theme.muted)
            }
            HStack {
                Button(analysis.done ? "Rouvrir" : "Marquer fait") {
                    var updated = analysis
                    updated.done.toggle()
                    _ = store.saveAnalysis(updated)
                }
                .buttonStyle(.bordered)
                Button("Modifier") { editing = analysis }.buttonStyle(.bordered)
                Spacer()
                Button(role: .destructive) {
                    store.deleteAnalysis(analysis.id)
                } label: { Image(systemName: "trash") }
            }
        }
        .padding(18)
        .dawaCard()
        .opacity(analysis.done ? 0.6 : 1)
    }
}

struct AnalysisEditorView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State private var draft: Analysis
    @State private var date: Date
    @State private var hasTime: Bool
    @State private var time: Date
    @State private var reminderTime: Date

    init(analysis: Analysis) {
        _draft = State(initialValue: analysis)
        _date = State(initialValue: DayMath.parse(analysis.date) ?? Date())
        _hasTime = State(initialValue: !analysis.time.isEmpty)
        _time = State(initialValue: DayMath.dateTime(day: DayMath.todayISO(),
                                                     time: analysis.time.isEmpty ? "08:00" : analysis.time) ?? Date())
        _reminderTime = State(initialValue: DayMath.dateTime(day: DayMath.todayISO(),
                                                             time: analysis.reminderTime) ?? Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nom (ex. T7lila dial dam)", text: $draft.name)
                DatePicker("Date", selection: $date, displayedComponents: .date)
                Toggle("Heure du rendez-vous", isOn: $hasTime)
                if hasTime {
                    DatePicker("Heure", selection: $time, displayedComponents: .hourAndMinute)
                }
                TextField("Laboratoire / lieu", text: $draft.place)
                Toggle("À jeun / sayem", isOn: $draft.fasting)
                DatePicker("Rappel quotidien dès J-10", selection: $reminderTime,
                           displayedComponents: .hourAndMinute)
                Section("Notes") {
                    TextEditor(text: $draft.notes).frame(minHeight: 80)
                }
            }
            .navigationTitle(draft.id > 0 ? "Modifier" : "Nouvelle analyse")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        var analysis = draft
                        let formatter = DateFormatter()
                        formatter.locale = Locale(identifier: "en_US_POSIX")
                        formatter.dateFormat = "HH:mm"
                        analysis.date = DayMath.iso(date)
                        analysis.time = hasTime ? formatter.string(from: time) : ""
                        analysis.reminderTime = formatter.string(from: reminderTime)
                        _ = store.saveAnalysis(analysis)
                        dismiss()
                    }
                    .disabled(draft.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

// MARK: - Inventaire

struct InventoryView: View {
    @EnvironmentObject var store: Store
    @State private var adjusting: Medication?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                let low = store.meds.filter { $0.isLowStock }
                if !low.isEmpty {
                    Label("\(low.count) médicament(s) en stock bas — recharge bientôt, batal.",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.amber)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .dawaCard()
                }
                ForEach(store.meds) { med in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            MedAvatar(med: med, image: store.photoImage(med), size: 44)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(med.name).font(.headline).foregroundStyle(Theme.ink)
                                Text(med.daysOfSupply.map { "≈ \(Int($0.rounded())) jours d'avance" } ?? "")
                                    .font(.caption).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Text("\(med.stock)")
                                .font(.title3.bold())
                                .foregroundStyle(med.isLowStock ? Theme.coral : Theme.teal)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.tealSoft)
                                Capsule()
                                    .fill(med.isLowStock ? Theme.coral : Theme.teal)
                                    .frame(width: geo.size.width * stockFraction(med))
                            }
                        }
                        .frame(height: 8)
                        HStack {
                            Button("+10") { store.adjustStock(medId: med.id, delta: 10, reason: "Recharge") }
                                .buttonStyle(.bordered)
                            Button("+30") { store.adjustStock(medId: med.id, delta: 30, reason: "Recharge") }
                                .buttonStyle(.bordered)
                            Button("+60") { store.adjustStock(medId: med.id, delta: 60, reason: "Recharge") }
                                .buttonStyle(.bordered)
                            Spacer()
                            Button("Ajuster") { adjusting = med }.buttonStyle(.bordered)
                        }
                    }
                    .padding(18)
                    .dawaCard()
                }
            }
            .padding(20)
        }
        .background(Theme.background)
        .navigationTitle("Inventaire")
        .sheet(item: $adjusting) { med in StockAdjustView(med: med) }
    }

    private func stockFraction(_ med: Medication) -> CGFloat {
        let reference = max(Double(med.lowStock) * 4, 30)
        return CGFloat(min(1, Double(med.stock) / reference))
    }
}

// MARK: - Rapport & export

struct ReportView: View {
    @EnvironmentObject var store: Store
    @State private var showImporter = false
    @State private var confirmImport: Data?
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(store.summaryReport())
                    .font(.system(.subheadline, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .dawaCard()
                ShareLink(item: store.summaryReport()) {
                    Label("Partager le rapport", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.bordered)
                ShareLink(item: store.exportCSV()) {
                    Label("Exporter CSV", systemImage: "tablecells")
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.bordered)
                ShareLink(item: BackupFile(data: store.exportBackupJSON()),
                          preview: SharePreview("Sauvegarde DawaTime")) {
                    Label("Exporter la sauvegarde JSON", systemImage: "arrow.down.doc")
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.bordered)
                Button {
                    showImporter = true
                } label: {
                    Label("Importer une sauvegarde JSON", systemImage: "arrow.up.doc")
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.bordered)
                Text("Sauvegarde compatible avec Android (mêmes tables). Photos non incluses.")
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            .padding(20)
        }
        .background(Theme.background)
        .navigationTitle("Rapport & export")
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result,
               url.startAccessingSecurityScopedResource(),
               let data = try? Data(contentsOf: url) {
                confirmImport = data
                url.stopAccessingSecurityScopedResource()
            }
        }
        .confirmationDialog("Importer cette sauvegarde ? Elle remplace les données locales.",
                            isPresented: Binding(get: { confirmImport != nil },
                                                 set: { if !$0 { confirmImport = nil } }),
                            titleVisibility: .visible) {
            Button("Importer et remplacer", role: .destructive) {
                if let data = confirmImport {
                    message = store.importBackupJSON(data)
                        ? "Sauvegarde importée ✓" : "Fichier non reconnu."
                }
                confirmImport = nil
            }
            Button("Annuler", role: .cancel) { confirmImport = nil }
        }
        .alert("DawaTime", isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } }
        )) {
            Button("OK", role: .cancel) { message = nil }
        } message: { Text(message ?? "") }
    }
}

struct BackupFile: Transferable {
    let data: Data
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }
            .suggestedFileName("dawatime-backup.json")
    }
}

// MARK: - Paramètres

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Binding var showDemo: Bool
    @State private var surprise: String?
    @State private var confirmReset = false
    @State private var notifStatus: UNAuthorizationStatus = .notDetermined

    var body: some View {
        Form {
            Section("Profil") {
                TextField("Prénom", text: Binding(
                    get: { store.data.settings.profileName },
                    set: { value in store.updateSettings { $0.profileName = value } }
                ))
                Picker("Je suis", selection: Binding(
                    get: { store.data.settings.gender },
                    set: { value in store.updateSettings { $0.gender = value } }
                )) {
                    ForEach(Gender.allCases, id: \.self) { gender in
                        Text(gender.label).tag(gender)
                    }
                }
                .pickerStyle(.segmented)
            }
            Section("Lignes en darija") {
                Toggle("Lignes en darija", isOn: Binding(
                    get: { store.data.settings.darijaLines },
                    set: { value in store.updateSettings { $0.darijaLines = value } }
                ))
                Text(store.data.settings.gender == .female
                     ? "Style doux : azwina, alfonon, hana 3la chkon…"
                     : "Style batal / bro / sadi9i uniquement.")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Ligne surprise 🎲") {
                    surprise = Darija.next(.med, settings: store.data.settings)
                        ?? "Lignes darija désactivées."
                }
                if let surprise {
                    Text(surprise).font(.subheadline.italic())
                }
            }
            Section("Rappels") {
                Toggle("Notifications", isOn: Binding(
                    get: { store.data.settings.notifications },
                    set: { value in
                        store.updateSettings { $0.notifications = value }
                        if value { Notifications.shared.requestAuthorization() }
                    }
                ))
                Picker("Durée de report", selection: Binding(
                    get: { store.data.settings.snoozeMinutes },
                    set: { value in store.updateSettings { $0.snoozeMinutes = value } }
                )) {
                    ForEach([5, 10, 15, 30], id: \.self) { Text("\($0) min").tag($0) }
                }
                Picker("Répéter si non confirmé", selection: Binding(
                    get: { store.data.settings.escalationMinutes },
                    set: { value in store.updateSettings { $0.escalationMinutes = value } }
                )) {
                    Text("Jamais").tag(0)
                    ForEach([15, 30, 60], id: \.self) { Text("Après \($0) min").tag($0) }
                }
                HStack {
                    Text("Autorisation notifications")
                    Spacer()
                    Text(statusLabel).foregroundStyle(.secondary)
                }
                if notifStatus != .authorized {
                    Button("Autoriser les notifications") {
                        Notifications.shared.requestAuthorization()
                        refreshStatus()
                    }
                }
                Text("iOS ne permet pas le plein écran type réveil Android : les rappels arrivent en notifications urgentes (time-sensitive) avec boutons Pris / Reporter / Sauter, même en mode Concentration.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Aide") {
                Button("Revoir la démo") { showDemo = true }
            }
            Section("Données") {
                Button(role: .destructive) { confirmReset = true } label: {
                    Text("Effacer toutes les données")
                }
            }
            Section("À propos") {
                HStack(spacing: 12) {
                    CapsuleMark(size: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("DawaTime iOS").font(.headline)
                        Text("100 % local · zéro pub · zéro tracking · \(Darija.totalPerGender) lignes darija par genre")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Paramètres")
        .onAppear { refreshStatus() }
        .confirmationDialog("Tout effacer ? Cette action est définitive.",
                            isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Tout effacer", role: .destructive) { store.resetAll() }
            Button("Annuler", role: .cancel) {}
        }
    }

    private var statusLabel: String {
        switch notifStatus {
        case .authorized, .provisional, .ephemeral: return "Autorisées ✓"
        case .denied: return "Refusées"
        default: return "À autoriser"
        }
    }

    private func refreshStatus() {
        Notifications.shared.authorizationStatus { status in
            DispatchQueue.main.async { notifStatus = status }
        }
    }
}
