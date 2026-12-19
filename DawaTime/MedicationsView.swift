import SwiftUI
import PhotosUI

struct MedicationsView: View {
    @EnvironmentObject var store: Store
    @State private var editing: Medication?
    @State private var creating = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if store.meds.isEmpty {
                        EmptyState(icon: "pills", title: "Aucun médicament",
                                   message: "Ajoute ton premier médicament : nom, photo si tu veux, horaires et stock.")
                    }
                    ForEach(store.meds) { med in
                        NavigationLink {
                            MedicationDetailView(medId: med.id)
                        } label: {
                            medRow(med)
                        }
                        .buttonStyle(.plain)
                    }
                    PrimaryButton(title: "Ajouter un médicament", icon: "plus") { creating = true }
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("Médicaments")
            .sheet(isPresented: $creating) {
                MedicationEditorView(med: Medication(id: 0, name: ""))
            }
        }
    }

    private func medRow(_ med: Medication) -> some View {
        HStack(spacing: 14) {
            MedAvatar(med: med, image: store.photoImage(med))
            VStack(alignment: .leading, spacing: 3) {
                Text(med.name).font(.headline).foregroundStyle(Theme.ink)
                Text([med.dosage, med.form].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.subheadline).foregroundStyle(Theme.muted)
                Text(med.times.sorted().joined(separator: " · "))
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("Stock \(med.stock)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(med.isLowStock ? Theme.coral : Theme.teal)
                if let days = med.daysOfSupply {
                    Text("≈ \(Int(days.rounded())) jours")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(Theme.muted)
        }
        .padding(18)
        .dawaCard()
    }
}

struct MedicationDetailView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let medId: Int
    @State private var editing = false
    @State private var adjusting = false
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            if let med = store.med(medId) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 16) {
                        MedAvatar(med: med, image: store.photoImage(med), size: 84)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(med.name).font(.title2.bold()).foregroundStyle(Theme.ink)
                            Text([med.dosage, med.form].filter { !$0.isEmpty }.joined(separator: " · "))
                                .foregroundStyle(Theme.muted)
                            Text("Stock : \(med.stock)" +
                                 (med.daysOfSupply.map { " · ≈ \(Int($0.rounded())) jours d'avance" } ?? ""))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(med.isLowStock ? Theme.coral : Theme.teal)
                        }
                        Spacer()
                    }
                    .padding(20)
                    .dawaCard()

                    scheduleCard(med)
                    stockCard(med)
                    historyCard(med)

                    PrimaryButton(title: "Modifier", icon: "pencil") { editing = true }
                    Button(role: .destructive) { confirmDelete = true } label: {
                        Text("Supprimer le médicament")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                }
                .padding(20)
            } else {
                EmptyState(icon: "pills", title: "Médicament introuvable", message: "Il a peut-être été supprimé.")
                    .padding(20)
            }
        }
        .background(Theme.background)
        .navigationTitle("Détail")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $editing) {
            if let med = store.med(medId) { MedicationEditorView(med: med) }
        }
        .sheet(isPresented: $adjusting) {
            if let med = store.med(medId) { StockAdjustView(med: med) }
        }
        .confirmationDialog("Supprimer ce médicament ?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Supprimer", role: .destructive) {
                store.deleteMed(medId)
                dismiss()
            }
            Button("Annuler", role: .cancel) {}
        }
    }

    private func scheduleCard(_ med: Medication) -> some View {
        let dayNames = ["", "Lun", "Mar", "Mer", "Jeu", "Ven", "Sam", "Dim"]
        return VStack(alignment: .leading, spacing: 8) {
            Label("Planification", systemImage: "clock.fill").font(.headline)
            Text("Heures : \(med.times.sorted().joined(separator: " · "))")
            Text("Jours : \(med.days.sorted().map { dayNames[$0] }.joined(separator: " "))")
            if !med.startDate.isEmpty { Text("Début : \(med.startDate)") }
            if !med.endDate.isEmpty { Text("Fin : \(med.endDate)") }
            if med.cycleOn > 0 && med.cycleOff > 0 {
                Text("Cycle : \(med.cycleOn) jours de prise / \(med.cycleOff) jours de pause")
            }
            if !med.notes.isEmpty { Text("Notes : \(med.notes)").foregroundStyle(Theme.muted) }
            Divider()
            Text("Prochaines prises").font(.subheadline.weight(.semibold))
            ForEach(nextDoses(med), id: \.self) { line in
                Text("• \(line)").font(.subheadline).foregroundStyle(Theme.muted)
            }
        }
        .font(.subheadline)
        .foregroundStyle(Theme.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .dawaCard()
    }

    private func nextDoses(_ med: Medication) -> [String] {
        var lines: [String] = []
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.dateFormat = "EEE d MMM"
        for offset in 0..<14 where lines.count < 5 {
            let day = DayMath.addingDays(offset, to: Date())
            guard med.isOn(day) else { continue }
            for time in med.times.sorted() where lines.count < 5 {
                if let fire = DayMath.dateTime(day: DayMath.iso(day), time: time), fire > Date() {
                    lines.append("\(formatter.string(from: day)) à \(time)")
                }
            }
        }
        return lines.isEmpty ? ["Aucune prise à venir"] : lines
    }

    private func stockCard(_ med: Medication) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Stock", systemImage: "shippingbox.fill").font(.headline)
            HStack {
                Text("\(med.stock) restant(s)")
                    .font(.title3.bold())
                    .foregroundStyle(med.isLowStock ? Theme.coral : Theme.teal)
                Spacer()
                Button("+10") { refill(med, 10) }.buttonStyle(.bordered)
                Button("+30") { refill(med, 30) }.buttonStyle(.bordered)
            }
            PrimaryButton(title: "Ajuster le stock", icon: "slider.horizontal.3") { adjusting = true }
        }
        .padding(18)
        .dawaCard()
    }

    private func refill(_ med: Medication, _ amount: Int) {
        store.adjustStock(medId: med.id, delta: amount, reason: "Recharge")
    }

    private func historyCard(_ med: Medication) -> some View {
        let history = store.stockHistory(medId: med.id)
        return VStack(alignment: .leading, spacing: 8) {
            Label("Historique du stock", systemImage: "list.bullet").font(.headline)
            if history.isEmpty {
                Text("Aucun ajustement pour le moment.")
                    .font(.subheadline).foregroundStyle(Theme.muted)
            }
            ForEach(history) { log in
                HStack {
                    Text(log.reason)
                    Spacer()
                    Text("\(log.delta >= 0 ? "+" : "")\(log.delta) → \(log.newStock)")
                        .monospacedDigit()
                        .foregroundStyle(log.delta >= 0 ? Theme.teal : Theme.coral)
                }
                .font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .dawaCard()
    }
}

struct StockAdjustView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let med: Medication
    @State private var exactText: String
    @State private var amountText = ""
    @State private var reason = "Correction"

    init(med: Medication) {
        self.med = med
        _exactText = State(initialValue: String(med.stock))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Stock actuel : \(med.stock)") {
                    HStack {
                        Button("−1") { step(-1) }.buttonStyle(.bordered)
                        Button("+1") { step(1) }.buttonStyle(.bordered)
                        Spacer()
                        TextField("Valeur exacte", text: $exactText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                        Button("Définir") {
                            if let value = Int(exactText) {
                                store.setStockLogged(medId: med.id, newStock: value, reason: reason)
                                dismiss()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                Section("Ajustement ± (perdu / trouvé…)") {
                    HStack {
                        TextField("Quantité", text: $amountText)
                            .keyboardType(.numberPad)
                        Button("−") { applyCustom(-1) }.buttonStyle(.bordered)
                        Button("+") { applyCustom(1) }.buttonStyle(.bordered)
                    }
                }
                Section("Motif") {
                    Picker("Motif", selection: $reason) {
                        ForEach(["Recharge", "Perdu", "Trouvé", "Correction"], id: \.self) { Text($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Raccourcis recharge") {
                    HStack {
                        Button("+10") { shortcut(10) }.buttonStyle(.bordered)
                        Button("+30") { shortcut(30) }.buttonStyle(.bordered)
                        Button("+60") { shortcut(60) }.buttonStyle(.bordered)
                    }
                }
            }
            .navigationTitle("Ajuster le stock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }

    private func step(_ delta: Int) {
        let value = store.adjustStock(medId: med.id, delta: delta, reason: reason)
        exactText = String(value)
    }

    private func applyCustom(_ sign: Int) {
        guard let amount = Int(amountText), amount > 0 else { return }
        store.adjustStock(medId: med.id, delta: sign * amount, reason: reason)
        dismiss()
    }

    private func shortcut(_ amount: Int) {
        store.adjustStock(medId: med.id, delta: amount, reason: "Recharge")
        dismiss()
    }
}

// MARK: - Editor

struct MedicationEditorView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State private var draft: Medication
    @State private var photoItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var pickedImage: UIImage?
    @State private var newTime = Date()
    @State private var useDates = false
    @State private var startDate = Date()
    @State private var endDate = Date()
    @State private var useEndDate = false

    private let forms = ["Comprimé", "Gélule", "Sirop", "Injection", "Gouttes", "Pommade", "Inhalateur", "Autre"]
    private let dayNames = ["Lun", "Mar", "Mer", "Jeu", "Ven", "Sam", "Dim"]

    init(med: Medication) {
        _draft = State(initialValue: med)
        _useDates = State(initialValue: !med.startDate.isEmpty)
        _useEndDate = State(initialValue: !med.endDate.isEmpty)
        _startDate = State(initialValue: DayMath.parse(med.startDate) ?? Date())
        _endDate = State(initialValue: DayMath.parse(med.endDate) ?? Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Photo (optionnel)") {
                    HStack(spacing: 14) {
                        MedAvatar(med: draft, image: pickedImage ?? store.photoImage(draft), size: 64)
                        VStack(alignment: .leading, spacing: 8) {
                            PhotosPicker(selection: $photoItem, matching: .images) {
                                Label("Choisir dans la galerie", systemImage: "photo.on.rectangle")
                            }
                            Button {
                                showCamera = true
                            } label: {
                                Label("Prendre une photo", systemImage: "camera.fill")
                            }
                            if pickedImage != nil || !draft.photoFile.isEmpty {
                                Button(role: .destructive) {
                                    pickedImage = nil
                                    draft.photoFile = ""
                                } label: {
                                    Label("Retirer la photo", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
                Section("Médicament") {
                    TextField("Nom", text: $draft.name)
                    TextField("Dosage (ex. 500 mg)", text: $draft.dosage)
                    Picker("Forme", selection: $draft.form) {
                        ForEach(forms, id: \.self) { Text($0) }
                    }
                    HStack {
                        Text("Couleur")
                        Spacer()
                        ForEach(Theme.medColors.indices, id: \.self) { index in
                            Circle()
                                .fill(Theme.medColors[index])
                                .frame(width: 26, height: 26)
                                .overlay(Circle().stroke(Color.primary,
                                                         lineWidth: draft.color == index ? 2.5 : 0))
                                .onTapGesture { draft.color = index }
                        }
                    }
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                }
                Section("Horaires") {
                    ForEach(draft.times.sorted(), id: \.self) { time in
                        HStack {
                            Label(time, systemImage: "clock")
                            Spacer()
                            Button(role: .destructive) {
                                draft.times.removeAll { $0 == time }
                            } label: { Image(systemName: "minus.circle.fill") }
                        }
                    }
                    HStack {
                        DatePicker("Nouvelle heure", selection: $newTime, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                        Spacer()
                        Button("Ajouter") {
                            let formatter = DateFormatter()
                            formatter.locale = Locale(identifier: "en_US_POSIX")
                            formatter.dateFormat = "HH:mm"
                            let value = formatter.string(from: newTime)
                            if !draft.times.contains(value) { draft.times.append(value) }
                        }
                        .buttonStyle(.bordered)
                    }
                    HStack(spacing: 6) {
                        ForEach(1...7, id: \.self) { day in
                            Text(dayNames[day - 1])
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(draft.days.contains(day) ? Theme.teal : Theme.tealSoft)
                                .foregroundStyle(draft.days.contains(day) ? .white : Theme.teal)
                                .clipShape(Capsule())
                                .onTapGesture {
                                    if draft.days.contains(day) {
                                        draft.days.removeAll { $0 == day }
                                    } else {
                                        draft.days.append(day)
                                    }
                                }
                        }
                    }
                }
                Section("Dates et cycle") {
                    Toggle("Date de début", isOn: $useDates)
                    if useDates {
                        DatePicker("Début", selection: $startDate, displayedComponents: .date)
                        Toggle("Date de fin", isOn: $useEndDate)
                        if useEndDate {
                            DatePicker("Fin", selection: $endDate, displayedComponents: .date)
                        }
                    }
                    Stepper("Cycle prise : \(draft.cycleOn) j", value: $draft.cycleOn, in: 0...90)
                    Stepper("Cycle pause : \(draft.cycleOff) j", value: $draft.cycleOff, in: 0...90)
                    Text("Exemple 21 / 7. Laisser 0 / 0 pour une prise continue.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("Stock") {
                    Stepper("Stock : \(draft.stock)", value: $draft.stock, in: 0...100000)
                    HStack {
                        Text("Valeur exacte")
                        Spacer()
                        TextField("Stock", value: $draft.stock, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                    }
                    Stepper("Seuil d'alerte : \(draft.lowStock)", value: $draft.lowStock, in: 0...1000)
                }
            }
            .navigationTitle(draft.id > 0 ? "Modifier" : "Nouveau médicament")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { save() }
                        .disabled(draft.name.trimmingCharacters(in: .whitespaces).isEmpty || draft.times.isEmpty || draft.days.isEmpty)
                }
            }
            .onChange(of: photoItem) { item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        pickedImage = image
                    }
                }
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { image in pickedImage = image }
                    .ignoresSafeArea()
            }
        }
    }

    private func save() {
        var med = draft
        med.startDate = useDates ? DayMath.iso(startDate) : ""
        med.endDate = useDates && useEndDate ? DayMath.iso(endDate) : ""
        let saved = store.saveMed(med)
        if let pickedImage {
            var updated = saved
            updated.photoFile = store.savePhoto(pickedImage, medId: saved.id)
            _ = store.saveMed(updated)
        }
        dismiss()
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) var dismiss
    let onImage: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onImage(image) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
