# DawaTime iOS 💊 — v11.0 (miroir Android v11)

App iOS originale de rappel de médicaments, SwiftUI, iOS 16+, **100 % local** :
aucune pub, aucun compte, aucun tracking, aucune gamification.
Même concept, mêmes écrans et même modèle de données que DawaTime Android v11,
code/design/textes originaux (clean-room, rien repris de MyTherapy).

> ⚠️ **Statut honnête** : ce projet a été écrit sur Linux, **sans Xcode**.
> Le code source est complet et relu, mais **aucun IPA n'a été compilé ni
> signé ici**. La première compilation se fait soit sur un Mac avec Xcode,
> soit via GitHub Actions (workflow fourni, runner macOS).

## Ce qui est dedans

- **Démo guidée 12 étapes** au premier lancement (features + « Comment
  régler »), rejouable dans Plus → Paramètres → Revoir la démo.
- **Aujourd'hui** : salutation, anneau d'observance, carte countdown t7lila,
  alertes stock bas, timeline Matin/Midi/Soir/Nuit, prises en retard,
  **Pris ✓ / Reporter / Sauter**, annuler (stock restauré).
- **Médicaments** : liste + détail, ajout/édition complète (nom, dosage,
  forme, couleur, **photo galerie ou appareil photo**, heures multiples,
  jours, dates début/fin, cycle prise/pause ex. 21/7, stock + seuil, notes).
- **Stock exact** : valeur exacte, steppers −1/+1, ajustement ±N
  (perdu/trouvé), motifs Recharge/Perdu/Trouvé/Correction, historique
  complet, raccourcis +10/+30/+60, alerte stock bas (max 1×/jour/médicament).
- **Progrès** : observance 7 et 30 jours, grille calendrier 30 jours,
  historique récent.
- **Mesures** : tension sys/dia, glycémie, poids, température, symptômes,
  notes, tendance, historique, suppression.
- **Rendez-vous** : lieu, questions en checklist cochable, rappel 1 h avant,
  marquer terminé.
- **Analyses (t7lila)** : countdown J-10, notification quotidienne
  « ba9i 9 iyam — 9 days to go » jusqu'à « Lyoum nhar t7lila ! », à jeun /
  sayem rappelé la veille et le jour même, badge J-10… sur la carte.
- **Lignes darija** : 132 lignes par genre (50 médicaments, 45 countdown,
  25 félicitations, 12 stock), shuffle-bag sans répétition.
  Homme = **batal / bro / sadi9i** uniquement ; Femme = doux
  **azwina / alfonon / hana 3la chkon…**. Lignes stock-aware
  (« Guess who's close to finish his/her medicine .... ») quand le stock
  approche de la fin. Interrupteur + « Ligne surprise 🎲 » dans Paramètres.
- **Rapport & export** : rapport texte partageable, export CSV,
  **sauvegarde JSON compatible Android** (mêmes tables/colonnes :
  `meds, intakes, measures, appointments, settings, stock_log, analyses`),
  import avec confirmation. Photos non incluses, comme sur Android.
- **Paramètres** : prénom, Homme/Femme, lignes darija, notifications,
  durée de report 5/10/15/30 min, escalade prise manquée Off/15/30/60,
  statut d'autorisation, revoir la démo, effacement des données.

Persistance : un fichier JSON Codable dans Application Support
(`dawatime.json`), photos réduites à 1024 px dans Documents/Photos.
Aucune dépendance externe (pas de SwiftData, pas de SPM).

## Notifications iOS — la vérité plateforme

Android permet le rappel **plein écran type réveil**. **iOS ne le permet
pas**, et aucun contournement propre n'existe. Le meilleur possible ici :

- Notifications **time-sensitive** (percent le mode Concentration) avec
  actions **Pris ✓ / Reporter / Sauter** directement sur la notification.
  L'entitlement `com.apple.developer.usernotifications.time-sensitive`
  est dans `DawaTime.entitlements` ; il faut activer la capability
  « Time Sensitive Notifications » sur l'App ID dans le compte développeur.
- **Critical alerts** (son même en mode silencieux) : entitlement spécial
  accordé par Apple sur demande, **non inclus**.
- Pas d'alarme exacte qui réveille l'écran : les notifications locales
  arrivent à l'heure, badge = prises en attente du jour.
- Report (snooze) et escalade (2 répétitions) avec **identifiants
  déterministes** médicament + date + heure programmée, annulés dès que
  pris/sauté, statut revérifié à l'action : une notification périmée ne
  peut jamais décompter le stock deux fois (leçon du bug Android v11).
- iOS limite à **64 notifications en attente** : planification sur 7 jours
  glissants, reprogrammée à chaque ouverture de l'app.

## Builder sans Mac : GitHub Actions

1. Crée un repo GitHub et pousse le contenu de `dawatime-ios/`.
2. Onglet **Actions** → workflow **DawaTime iOS** → il tourne tout seul au
   push, ou bouton **Run workflow**.
3. Le runner macOS compile le simulateur puis archive en **non signé**,
   et publie l'artefact `DawaTime-iOS-unsigned.zip` (`.app` + `.xcarchive`).

Un build non signé **ne s'installe pas tel quel** sur un iPhone. Options :

- **AltStore / SideStore** (gratuit) : signe l'app avec ton Apple ID
  personnel depuis un ordinateur. Limite compte gratuit : **expiration
  7 jours**, à re-signer chaque semaine, 3 apps max.
- **Apple Developer Program** (99 $/an) : signature propre, **TestFlight**
  pour installer sans câble, validité 90 jours par build, puis App Store.

## Builder avec un Mac (Xcode)

1. Ouvre `DawaTime.xcodeproj` dans Xcode 15+.
2. Cible **DawaTime** → Signing & Capabilities : choisis ton équipe
   (Apple ID personnel suffit pour tester sur ton iPhone).
3. Si Xcode refuse le bundle id `com.dawatime.app` (déjà pris), change-le
   en quelque chose d'unique, ex. `com.tonnom.dawatime`.
4. Active la capability **Time Sensitive Notifications** si elle est
   proposée pour ton compte ; sinon retire la clé de
   `DawaTime.entitlements` (les rappels restent normaux, sans percer
   Concentration).
5. Branche l'iPhone, sélectionne-le, ▶ Run. Sur l'iPhone : Réglages →
   Général → VPN et gestion de l'appareil → faire confiance au développeur.
6. Autorise les notifications au premier lancement.

## Structure du projet

```
dawatime-ios/
├── DawaTime.xcodeproj/          (projet + scheme partagé DawaTime)
├── DawaTime/
│   ├── DawaTimeApp.swift        entrée, replanification au premier plan
│   ├── Models.swift             modèle miroir Android (Db.java)
│   ├── Store.swift              persistance JSON, transitions stock/prises,
│   │                            rapport/CSV/sauvegarde compatible Android
│   ├── Darija.swift             264 lignes (132 Homme + 132 Femme)
│   ├── Notifications.swift      rappels, snooze, escalade, countdown J-10
│   ├── Theme.swift              design épuré, cartes, anneau, avatars
│   ├── RootView.swift           onglets + Aujourd'hui
│   ├── MedicationsView.swift    liste, détail, éditeur, photo, stock
│   ├── ProgressMeasuresView.swift  progrès + mesures
│   ├── MoreView.swift           RDV, analyses, inventaire, rapport, réglages
│   ├── DemoView.swift           démo guidée 12 étapes
│   ├── DawaTime.entitlements    time-sensitive notifications
│   └── Assets.xcassets/         icône + couleur d'accent
├── .github/workflows/ios.yml    CI macOS : simulateur + archive non signée
└── README_IOS.md                ce fichier
```

## Parité Android v11 → iOS

| Feature | Android v11 | iOS |
|---|---|---|
| Démo guidée 12 étapes | ✅ | ✅ |
| Aujourd'hui Pris/Reporter/Sauter/Annuler | ✅ | ✅ |
| Médicaments + photo + cycle | ✅ | ✅ |
| Stock exact + historique + motifs | ✅ | ✅ |
| Progrès 7/30 j + calendrier | ✅ | ✅ |
| Mesures, rendez-vous, inventaire | ✅ | ✅ |
| T7lila countdown J-10 quotidien | ✅ | ✅ |
| Lignes darija Homme/Femme + stock | ✅ | ✅ |
| Escalade prise manquée | ✅ | ✅ |
| Rapport / CSV / sauvegarde JSON | ✅ | ✅ (compatible) |
| Rappel plein écran type réveil | ✅ | ❌ limite iOS → time-sensitive |
| Alarme exacte / réveil écran | ✅ | ❌ limite iOS |
| Widget écran d'accueil | ❌ (suggéré) | ❌ (suggéré) |
