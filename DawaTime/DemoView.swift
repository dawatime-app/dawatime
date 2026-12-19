import SwiftUI

/// Guided demo, first use + replay (Plus → Paramètres → Revoir la démo).
/// 12 illustrated steps: what the feature does + "Comment régler" concretely.
struct DemoView: View {
    @EnvironmentObject var store: Store
    let firstUse: Bool
    let onFinish: () -> Void

    @State private var step = 0
    @State private var name = ""
    @State private var gender: Gender = .male

    private struct Step {
        let icon: String
        let title: String
        let text: String
        let howTo: String
    }

    private let steps: [Step] = [
        Step(icon: "capsule.fill", title: "Bienvenue sur DawaTime",
             text: "Ton rappel de médicaments, 100 % local : aucune pub, aucun compte, aucun tracking. Juste toi, ton dwa, et des lignes darija pour sourire.",
             howTo: "Suis cette démo de 12 étapes, ou passe-la avec « Passer ». Tu pourras la revoir dans Plus → Paramètres."),
        Step(icon: "pills.fill", title: "Ajouter un médicament",
             text: "Nom, dosage, forme, couleur, photo de la boîte si tu veux, et stock de départ.",
             howTo: "Onglet Médicaments → « Ajouter un médicament ». Photo : galerie ou appareil photo, optionnel."),
        Step(icon: "clock.fill", title: "Horaires, jours et cycle",
             text: "Plusieurs heures par jour, jours de la semaine, dates de début/fin, et cycles type 21 jours de prise / 7 de pause.",
             howTo: "Dans l'éditeur du médicament : ajoute les heures, touche les jours Lun…Dim, règle le cycle si besoin."),
        Step(icon: "sun.max.fill", title: "Aujourd'hui : Pris, Reporter, Sauter",
             text: "La timeline du jour (Matin, Midi, Soir, Nuit) avec anneau d'observance et prises en retard surlignées.",
             howTo: "« Pris ✓ » confirme et décompte le stock, « Reporter » repousse, « Sauter » passe. « Annuler » restaure le stock."),
        Step(icon: "bell.badge.fill", title: "Rappels urgents iOS",
             text: "À l'heure de la prise, une notification urgente (time-sensitive) avec boutons Pris / Reporter / Sauter, même en mode Concentration.",
             howTo: "Autorise les notifications quand iOS le demande. iOS ne permet pas le plein écran type réveil Android, c'est la limite de la plateforme."),
        Step(icon: "shippingbox.fill", title: "Stock exact, jamais deviné",
             text: "Stock éditable au comprimé près : valeur exacte, perdu, trouvé, recharge, avec historique de chaque ajustement.",
             howTo: "Détail du médicament ou Inventaire → « Ajuster le stock ». Alerte automatique quand le stock devient bas."),
        Step(icon: "heart.text.square.fill", title: "Mesures",
             text: "Tension, glycémie, poids, température, symptômes et notes, avec tendance et historique.",
             howTo: "Onglet Mesures → choisis le type, entre la valeur, Enregistrer."),
        Step(icon: "calendar.badge.clock", title: "Rendez-vous",
             text: "Médecin, date, lieu, et tes questions à poser en checklist cochable. Rappel 1 h avant.",
             howTo: "Plus → Rendez-vous → « Ajouter ». Une question par ligne, coche-les pendant la visite."),
        Step(icon: "testtube.2", title: "Analyses (t7lila) countdown",
             text: "Compte à rebours J-10 : une notification chaque jour, « ba9i 9 iyam, 9 days to go », jusqu'à « Lyoum nhar t7lila ! ».",
             howTo: "Plus → Analyses (t7lila) → date, laboratoire, à jeun / sayem si besoin, heure du rappel quotidien."),
        Step(icon: "text.bubble.fill", title: "Lignes darija Homme / Femme",
             text: "132 lignes surprises par genre, jamais deux fois la même de suite. Homme : batal / bro / sadi9i. Femme : azwina, alfonon, hana 3la chkon…",
             howTo: "Plus → Paramètres → Je suis : Homme / Femme. Bouton « Ligne surprise 🎲 » pour tester."),
        Step(icon: "doc.text.fill", title: "Rapport, export, sauvegarde",
             text: "Rapport partageable pour le médecin, export CSV, et sauvegarde JSON compatible avec la version Android.",
             howTo: "Plus → Rapport & export. Importer une sauvegarde remplace les données locales, photos non incluses."),
        Step(icon: "checkmark.seal.fill", title: "Prêt à commencer",
             text: "Dernier réglage : ton prénom et Homme / Femme pour les lignes darija. Après ça, ajoute ton premier médicament et les rappels commencent.",
             howTo: "Remplis ci-dessous puis « Commencer », ou utilise les actions rapides.")
    ]

    var body: some View {
        VStack(spacing: 0) {
            progressHeader
            TabView(selection: $step) {
                ForEach(steps.indices, id: \.self) { index in
                    stepView(steps[index], index: index)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            footer
        }
        .background(Theme.background)
        .onAppear {
            name = store.data.settings.profileName
            gender = store.data.settings.gender
        }
    }

    private var progressHeader: some View {
        VStack(spacing: 10) {
            HStack {
                CapsuleMark(size: 34)
                Text("DawaTime").font(.headline)
                Spacer()
                Text("Étape \(step + 1)/\(steps.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.muted)
                if firstUse {
                    Button("Passer") { step = steps.count - 1 }
                        .font(.subheadline.weight(.semibold))
                }
            }
            ProgressView(value: Double(step + 1), total: Double(steps.count))
                .tint(Theme.teal)
        }
        .padding(20)
    }

    private func stepView(_ stepData: Step, index: Int) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                ZStack {
                    Circle().fill(Theme.tealSoft).frame(width: 132, height: 132)
                    Image(systemName: stepData.icon)
                        .font(.system(size: 54))
                        .foregroundStyle(Theme.teal)
                }
                .padding(.top, 18)
                Text(stepData.title)
                    .font(.title2.bold())
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                Text(stepData.text)
                    .font(.body)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: 6) {
                    Label("Comment régler", systemImage: "wrench.and.screwdriver.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.teal)
                    Text(stepData.howTo)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .dawaCard()

                if index == steps.count - 1 {
                    finalStepForm
                }
            }
            .padding(24)
        }
    }

    private var finalStepForm: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("Prénom (optionnel)", text: $name)
                .textFieldStyle(.roundedBorder)
            Text("Je suis :").font(.subheadline.weight(.semibold))
            Picker("Je suis", selection: $gender) {
                ForEach(Gender.allCases, id: \.self) { value in
                    Text(value.label).tag(value)
                }
            }
            .pickerStyle(.segmented)
            if firstUse {
                PrimaryButton(title: "💊 Ajouter mon premier médicament") {
                    finish()
                }
                Button("🔔 Autoriser les rappels") {
                    Notifications.shared.requestAuthorization()
                    finish()
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)
            }
        }
        .padding(18)
        .dawaCard()
    }

    private var footer: some View {
        HStack(spacing: 12) {
            if step > 0 {
                Button("Précédent") { withAnimation { step -= 1 } }
                    .buttonStyle(.bordered)
            }
            Spacer()
            HStack(spacing: 5) {
                ForEach(steps.indices, id: \.self) { index in
                    Circle()
                        .fill(index == step ? Theme.teal : Theme.tealSoft)
                        .frame(width: 7, height: 7)
                }
            }
            Spacer()
            if step < steps.count - 1 {
                Button("Suivant") { withAnimation { step += 1 } }
                    .buttonStyle(.borderedProminent)
            } else {
                Button(firstUse ? "Commencer" : "Terminer") { finish() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
    }

    private func finish() {
        store.updateSettings { settings in
            settings.profileName = name
            settings.gender = gender
            settings.onboarded = true
        }
        Notifications.shared.requestAuthorization()
        onFinish()
    }
}
