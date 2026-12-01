# Soon — instructions pour Claude Code

App macOS de barre des menus : affiche le temps avant la prochaine réunion, la fait rejoindre en un raccourci, l'alerte juste avant (carte façon notification), propose ses prochains créneaux disponibles. Calendriers lus par EventKit, liens trouvés par règles puis, en dernier recours, par Apple Intelligence (FoundationModels). Swift 6 en concurrence stricte, SwiftUI + AppKit, macOS 27 minimum, Mac avec puce Apple. Spécification d'origine : `SPEC.md` du propriétaire (hors dépôt) ; les écarts retenus sont décrits ici.

## Documents du dépôt

| Fichier | Public | Contenu |
|---|---|---|
| `README.md` (anglais) + `README.fr.md` (français) | utilisateurs | installation (.dmg et Homebrew), usage, réglages, confidentialité, dépannage. **Rien sur le développement.** |
| `CONTRIBUTING.md` | contributeurs | préparer son Mac, signature, Soon Dev, Xcode, tests, captures hors écran, build, organisation du code, règles, PR |
| `TESTING.md` | contributeurs | vérifications à faire à la main (plein écran, plusieurs écrans, VoiceOver, partage d'écran…) |
| `CHANGELOG.md` | tous | nouveautés par version |
| `docs/RELEASING.md` | mainteneur | publication d'une version, .dmg, Homebrew, certificat, notarisation |
| `docs/ICON.md` | contributeurs | icône Liquid Glass, calques, icône de la barre des menus |
| `SECURITY.md` | tous | signalement privé des failles (GitHub « Report a vulnerability ») |
| `CODE_OF_CONDUCT.md` | tous | Contributor Covenant 2.1, texte officiel repris de Recto : ne pas réécrire ; contact en message privé sur X (@mguyard), jamais l'e-mail du mainteneur |
| `.github/` | GitHub | formulaires de tickets, modèle de PR, labels, notes de Release classées, Dependabot, workflows, FUNDING |

**Langues.** Toute la documentation publique et les fichiers `.github/` sont en **anglais**, sauf `README.fr.md`. `README.md` et `README.fr.md` disent la même chose : toute modification de l'un se reporte dans l'autre, dans le même changement, avec les libellés exacts de l'interface dans chaque langue (`Packaging/Localization/*.lproj`). Les commentaires du code restent en français. Tickets et PR sont acceptés en anglais ou en français.

Une modification visible par l'utilisateur (fonction, réglage, raccourci, autorisation) met à jour les deux README dans le même changement. Une modification de l'outillage met à jour CONTRIBUTING.md ou docs/.

**Homebrew.** Le cask vit dans [mguyard/homebrew-tap](https://github.com/mguyard/homebrew-tap) (`Casks/soon.rb`, à créer à la première Release). `release.sh` y reporte version et SHA-256.

**Famille d'apps.** Soon reprend l'identité visuelle de Recto (`../Recto`) : barre latérale à tuiles colorées, `TilePalette`, fond en dégradé, groupes en verre, présentation (`UI/Style.swift` est une copie de `OnboardingStyle.swift` de Recto, sauf `OnboardingWallpaper` : neuf dégradés radiaux au lieu d'un `MeshGradient`, qui coûtait environ 90 Mo de mémoire graphique, gardés après la fermeture de la fenêtre). En cas de doute sur une convention, faire comme Recto.

## Priorité des règles ECC

`.claude/rules/ecc/` (`common`, `swift`) vient du plugin ECC et reste identique à l'original, pour pouvoir le mettre à jour sans fusion. Ce sont des conseils génériques. **En cas de désaccord, ce fichier l'emporte.** Divergences connues :

| Une règle ECC dit | Soon fait |
|---|---|
| SwiftFormat / SwiftLint, hooks de formatage | Aucun outil configuré. Suivre le style du fichier modifié ; ne jamais reformater un fichier entier. |
| TDD, 80 % de couverture, tests E2E | Swift Testing via SwiftPM (`swift test`, `Tests/SoonTests/`), limité à la logique pure de `Core/` (détection et désenveloppement des liens, réécriture native, filtres, planification, alertes, Concentration, décompte, résumé du jour, créneaux disponibles, garde-fou de l'IA) et à `AppVersion`. Pas d'objectif de couverture, pas de tests d'interface ni de tests touchant EventKit : ceux-là se vérifient à la main (`TESTING.md`) ou par les captures hors écran. Une correction de bug dans `Core/` ajoute un test qui le reproduit ; un lien non trouvé ajoute une invitation fictive au corpus. |
| `throws` typés | Pas imposés : les erreurs restent `Error` (EventKit, FoundationModels, Process). |
| Immutabilité partout, `struct` par défaut | Les modèles (`Meeting`, `AlertMemory`, réglages regroupés…) sont des `struct` ; les mises à jour passent par des copies (`with(link:)`, `markingShown`, `snoozing`). AppKit et SwiftUI imposent des contrôleurs `final class` à état mutable (`AppController.shared`, `Preferences.shared`, fenêtres). |
| Repository, enveloppe d'API, SQL, XSS, CSRF, rate limiting | Hors sujet : ni serveur, ni base de données. Les données viennent de Calendrier (EventKit). |
| Fichiers de 800 lignes maximum | Respecté. Une vue qui grossit s'extrait dans son propre fichier (les sections des réglages sont réparties en `GeneralPanes`, `CalendarPanes`, `AvailabilityPane`, `JoinPanes`). |
| Recherche GitHub, PRD et documents de conception avant de coder | Disproportionné ici. Lire le code existant (et Recto) suffit ; proposer un plan pour un changement important. |

## Carte du code

```
Sources/Soon/
├── App/
│   ├── main.swift              # point d'entrée ; app sans Dock (LSUIElement)
│   ├── AppDelegate.swift       # lancement, raccourcis globaux, présentation au premier lancement, menu Édition
│   ├── AppController.swift     # point central : Calendrier, affichage, minuteurs, alertes, Concentration, fenêtres
│   ├── Preferences.swift       # réglages (UserDefaults), raccourcis par défaut, valeurs regroupées pour Core/
│   ├── UpdateChecker.swift     # nouvelles versions (GitHub), AppVersion (repris de Recto, testé)
│   ├── Log.swift               # os.Logger par catégorie (calendar, scheduler, join, alert, focus, ai)
│   └── L10n.swift              # traductions : L10n.t / L10n.f
├── Core/                       # logique pure, sans interface ni EventKit, testée
│   ├── Meeting.swift           # modèle de réunion
│   ├── MeetingLinkDetector.swift, LinkUnwrapper.swift, InvitationText.swift   # liens (F2)
│   ├── NativeLinkRewriter.swift   # https → zoommtg:// / msteams: / webex://
│   ├── LinkGrounding.swift     # garde-fou de l'IA : le lien doit figurer tel quel dans l'invitation
│   ├── EventFilter.swift       # filtres (F6)
│   ├── Scheduler.swift         # en cours, prochaine, à rejoindre, minute suivante
│   ├── StatusDisplay.swift     # texte, icône, bulle d'aide et VoiceOver de la barre des menus (F1)
│   ├── CountdownFormatter.swift, TextTruncation.swift
│   ├── AlertPlanner.swift      # alertes : échéance, rattrapage après veille, report plafonné (F4)
│   ├── FocusPlanner.swift      # périodes de Concentration, réunions qui s'enchaînent (F7)
│   ├── DaySummary.swift        # heures de travail (jours, pause), statistiques et phrase du résumé du jour (F9)
│   └── FreeSlotFinder.swift    # prochains créneaux disponibles et leur texte copié
├── Calendar/CalendarService.swift   # EventKit → Meeting, calendriers, notifications de changement
├── Intelligence/               # AILinkExtractor (FoundationModels, ExtractedAccess), DaySummaryPhraser, AILinkQueue (file et cache 7 jours)
├── Automation/                 # HotKeyCenter (Carbon, repris de Recto), MeetingJoiner (app native ou navigateur), FocusAutomation (`shortcuts`)
└── UI/                         # StatusItemController, MenuBarGlyph, AgendaMenuBuilder, AlertWindowController, Style (Recto), Snapshots (#if DEBUG)
    ├── Settings/               # SettingsView (barre latérale, fenêtre, ShortcutRecorder) + GeneralPanes, CalendarPanes, AvailabilityPane, JoinPanes
    └── Onboarding/             # présentation, une page par fonction : OnboardingWindow (état, fenêtre), OnboardingPages (bienvenue, Calendrier, éléments communs), OnboardingSetupPages (réglages)
Tests/SoonTests/                # Swift Testing, @testable import Soon (SwiftPM uniquement, pas dans project.yml)
└── Fixtures/Invitations/       # corpus d'invitations fictives, attendus dans InvitationCorpusTests.swift
```

Aucune dépendance externe.

## Invariants

- **Sobriété.** L'app tourne en permanence : au repos, un seul minuteur calé sur la minute suivante (tolérance 1 s) et un minuteur ponctuel pour la prochaine alerte ou le prochain changement de Concentration (tolérance 0,5 s). Jamais de minuteur à la seconde hors de l'alerte (décompte visible). Le menu se construit à l'ouverture (`menuNeedsUpdate`). Calendrier est relu sur `EKEventStoreChanged` (regroupé à 1 s), au réveil, au changement d'heure, de fuseau ou de jour, et quand un réglage change. Réglages, présentation et alerte sont créés à l'ouverture et libérés à la fermeture. Tout nouveau minuteur doit suivre ce modèle.
- **Discret par défaut.** Le titre d'une réunion n'apparaît jamais dans la barre des menus avec les réglages par défaut (seulement dans la bulle d'aide et pour VoiceOver).
- **L'IA n'invente rien.** Un lien proposé par le modèle passe par `LinkGrounding.accept` : adresse http(s) présente en entier, telle quelle, dans le texte de l'invitation. Les statistiques du résumé sont calculées par le code ; le modèle ne fait que les tourner en phrase, sans voir le contenu des réunions.
- **Tout reste sur le Mac.** Un seul accès réseau : `UpdateChecker` (demandé par le propriétaire, comme dans Recto) — API publique GitHub, session éphémère, `User-Agent` générique, au lancement puis au plus une fois par jour à l'ouverture du menu ou des réglages, désactivable (Réglages › À propos). N'ajouter aucun autre appel réseau (ni télémétrie) sans demande explicite.
- **Journal.** Jamais de titre, note ou adresse de réunion en clair dans `os.Logger` : interpolation `.private` (par défaut) ou rien.
- **Textes d'interface.** Toujours `L10n.t("Texte anglais")` ou `L10n.f(...)` ; la clé est le texte anglais. Les textes du décompte et du résumé passent par `CountdownFormatter.localize` / `format` (même table, vérifiés par le même script, testés en français depuis le fichier du dépôt). Après tout ajout : traduire dans `Packaging/Localization/fr.lproj/Localizable.strings`, puis `python3 Scripts/check-l10n.py --fix-en` doit afficher 0 problème. Durées avec espaces insécables.
- **Commentaires du code en français.**
- **Swift 6 strict, sans avertissement** (`SWIFT_STRICT_CONCURRENCY: complete`). Interfaces et contrôleurs `@MainActor` ; `Core/` reste `Sendable` et sans état.
- **App non sandboxée** (`Packaging/Soon.entitlements`) : nécessaire pour lancer `/usr/bin/shortcuts` (Concentration). Runtime renforcé en Release, autorisation Calendrier déclarée.
- **Soon et Soon Dev.** Release : « Soon », `com.mguyard.soon`. Debug (Xcode) : « Soon Dev », `com.mguyard.soon.debug`, conçue pour tourner en même temps que la version installée : réglages et autorisation Calendrier séparés, raccourci par défaut ⌃⌥⇧J (au lieu de ⌃⌥J, `#if DEBUG` dans `Preferences`), marteau sur l'icône (`MenuBarGlyph`). Le nom vient de `SOON_DISPLAY_NAME` (`project.yml`) ; `build-app.sh` le remplace par « Soon ». Le fichier s'appelle `Soon Dev.app` (`PRODUCT_NAME` de la configuration Debug ; le module Swift reste `Soon`, `PRODUCT_MODULE_NAME`) : deux apps nommées `Soon.app` se confondent dans Réglages Système, et autoriser l'une retire l'autorisation de l'autre.
- **Alerte avant une réunion.** Carte façon notification, en haut à droite de chaque écran choisi : `glassEffect` (Liquid Glass, suit l'apparence du système), panneau `nonactivatingPanel` qui **ne prend jamais le clavier** à l'apparition (une frappe en cours, ↩︎ compris, ne doit pas rejoindre ou ignorer par accident), premier clic actif. Niveau `.screenSaver`, tous les Spaces, au-dessus des apps en plein écran, `sharingType = .none` si « Masquer l'alerte dans les partages d'écran » (par défaut). Une carte par réunion, même simultanées, empilées comme des notifications (`AlertStack` : une alerte sans réponse ne retarde jamais la suivante). Jamais deux fois pour la même occurrence (mémoire du jour) ; retrait automatique après le délai choisi (`AlertSettings.removalDelay`, 5 min par défaut, ou jamais), toujours au plus tard à la fin de la réunion ; ce même délai borne le rattrapage après une veille, le report et la mémoire (`AlertPlanner.deadline`, `retention`). « Maintenant » pendant la première minute après le début, puis l'en-tête devient « Commencée depuis m:ss », en orange. Icône de l'app : `StatusItemController.appIcon` (`NSApp.applicationIconImage` rend une icône générique pour une icône .icon).
- **Verre et matériaux.** Jamais de `Material` (`.regularMaterial`…) posé sur du Liquid Glass : un matériau peut puiser derrière la fenêtre, et les bords du verre montraient alors les fenêtres d'autres apps (invisible dans les captures, visible à l'écran). Les blocs sur un panneau en verre utilisent `.glassEffect(.regular)`, comme Recto.
- **Créneaux disponibles.** Calculés à la demande (ouverture du sous-menu `LazyMenu`, raccourci), jamais par minuteur : deux semaines de Calendrier lues sans détection de liens.
- **Version** : uniquement `MARKETING_VERSION` dans `project.yml`, en trois nombres (`1.0.0`). Numéro de build : nombre de commits (`build-app.sh`).
- **Versions sémantiques** (demande du propriétaire), d'après les commits depuis la dernière Release : au moins un `feat` → deuxième nombre (`1.0.1` → `1.1.0`) ; seulement des `fix` (et `docs`, `chore`…) → dernier nombre (`1.1.0` → `1.1.1`) ; changement incompatible → premier nombre. Chaque PR visible par l'utilisateur ajoute sa ligne au `CHANGELOG.md`, sous `## Unreleased`. Le passage de version est une PR `chore: bump version to X.Y.Z` (comme Recto) qui change `MARKETING_VERSION` et date cette section (`## X.Y.Z — AAAA-MM-JJ`). Chaque section classe ses lignes par type, dans cet ordre : `### ✨ New features` (`feat`), `### 🐞 Bug fixes` (`fix`), `### 🔧 Maintenance` (outillage, documentation). Les notes de la Release ne reprennent pas le CHANGELOG (doublon) : `release.sh` y met l'installation et le SHA-256, puis la liste des PR fusionnées générée par GitHub, classée par label.
- **Projet Xcode** : `Soon.xcodeproj` est généré par `xcodegen` depuis `project.yml` et ignoré par git. Ne jamais le modifier à la main.

## Commandes

```bash
xcodegen                                                    # régénère Soon.xcodeproj
xcodebuild -project Soon.xcodeproj -scheme Soon -configuration Debug build
./Scripts/check.sh [--no-build]                             # tests, traductions, README, compilation Release (hook pre-push)
swift test                                                  # tests de Core/
python3 Scripts/check-l10n.py --fix-en                      # 0 problème attendu
./Scripts/build-app.sh [--install] [--dmg]                  # app complète (Release) ; --dmg pilote le Finder (autorisation Automatisation la première fois)
./Scripts/release.sh [--draft]                              # publication : voir docs/RELEASING.md
python3 Scripts/make_icon.py                                # icône : assemble .icon, PNG et .icns depuis Packaging/Icon
swift Scripts/make_dmg_background.swift                     # fond de la fenêtre du .dmg (Packaging/dmg-background.tiff)
./Scripts/create-signing-cert.sh                            # certificat « Soon Code Signing »
open -W -n "<Soon Dev.app>" --args --snapshots <dossier>    # captures hors écran (Debug) + agenda.txt (titres masqués)
```

Pour une compilation de vérification, utiliser un `-derivedDataPath` dans le dossier temporaire de session, puis le supprimer.

Schémas : `Soon` (langue du système), `Soon EN` et `Soon FR` (langue forcée).

## Signature et secrets

- La signature locale se déclare dans `Packaging/Local.xcconfig`, **ignoré par git** : ne jamais le commiter ni recopier son contenu (Team ID, identité) dans un fichier suivi.
- Identités de signature et profil de notarisation viennent de variables d'environnement (`SOON_SIGN_IDENTITY`, `SOON_NOTARY_PROFILE`), jamais commitées.
- Le `.dmg` n'est jamais signé avec le certificat auto-signé (un `.dmg` téléchargé ainsi signé est refusé à l'ouverture, sans « Ouvrir quand même ») : seulement avec un Developer ID. L'app qu'il contient, elle, est signée.
- Le certificat « Soon Code Signing » et sa clé privée vivent dans le trousseau du mainteneur. Ne jamais exporter la clé dans le dépôt, un ticket ou un fichier temporaire conservé.
- Les données d'exemple (corpus d'invitations, captures, documentation, tickets) sont **fictives**. Ne jamais publier un vrai titre de réunion, nom, e-mail, lien ou identifiant de réunion, ni un chemin de la machine du mainteneur.

## Git et GitHub

- **Ne pas commiter ni pousser sans demande.** L'utilisateur relit les changements d'abord.
- Branche principale : `main`. **Tout passe par une pull request vers `main`, dans tous les cas** (demande du propriétaire), passage de version compris : jamais de push direct sur `main`. Les notes de Release sont la liste des PR fusionnées ; un commit poussé directement n'y figurerait pas. Branche `<type>/<sujet>`, PR fusionnée en « squash » (titre de la PR = message du commit) avec suppression de la branche.
- Messages de commit et titres de PR en **anglais**, au format Conventional Commits : `<type>: <description>`, types `feat`, `fix`, `docs`, `refactor`, `perf`, `test`, `chore`, `ci`. `semantic-prs.yml` vérifie le titre des PR et pose le label du type ; `.github/release.yml` classe les notes de Release d'après ces labels.
- Pas de CI de compilation (comme Recto) : ne pas en ajouter sans demande. La vérification est locale : `.githooks/pre-push` lance `Scripts/check.sh` (activé par `git config core.hooksPath .githooks`).
- **Aucune auto-référence** : pas de `Co-Authored-By: Claude`, pas de mention de l'assistant, dans les commits, PR, tickets ou Releases.
- `gh` est installé et connecté : c'est le moyen d'accéder à GitHub.
- Demander avant toute action visible de l'extérieur : push, Release, tag, ticket, commentaire.

## Vérifier

Les affirmations se vérifient, elles ne s'énoncent pas : lire le code, lancer la commande. Avant de dire qu'un changement est terminé : `./Scripts/check.sh` passe (compilation sans avertissement, `swift test`, traductions, sections des README), et le README est à jour si le changement est visible par l'utilisateur. Une interface modifiée se vérifie à l'écran ou par les captures hors écran (le verre teinté ne s'y rend pas). Ce qui n'a pas pu être testé dans l'app se dit explicitement.
