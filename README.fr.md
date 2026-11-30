<p align="center">
  <img src="Packaging/Icon/AppIcon.svg" width="160" alt="Icône de Soon" />
</p>

<h1 align="center">Soon</h1>

<p align="center">
  <strong>Le temps avant votre prochaine réunion, dans la barre des menus.<br />
  Et un seul raccourci pour la rejoindre.</strong>
</p>

<p align="center">
  🇬🇧 <a href="README.md">English</a> · 🇫🇷 <strong>Français</strong>
</p>

<p align="center">
  <a href="https://github.com/mguyard/Soon/releases/latest"><img src="https://img.shields.io/github/v/release/mguyard/Soon?label=version&color=6D55F0" alt="Dernière version" /></a>
  <a href="https://github.com/mguyard/Soon/releases/latest"><img src="https://img.shields.io/github/release-date/mguyard/Soon?label=publi%C3%A9e%20le&color=6D55F0" alt="Date de la dernière version" /></a>
  <a href="https://github.com/mguyard/Soon/releases"><img src="https://img.shields.io/github/downloads/mguyard/Soon/total?label=t%C3%A9l%C3%A9chargements&color=6D55F0" alt="Téléchargements" /></a>
</p>
<p align="center">
  <img src="https://img.shields.io/badge/macOS-27%2B-5A86FF?logo=apple&logoColor=white" alt="macOS 27 ou plus récent" />
  <img src="https://img.shields.io/badge/puce-Apple%20Silicon-5A86FF" alt="Mac avec puce Apple" />
  <img src="https://img.shields.io/github/languages/top/mguyard/Soon?color=F05138&logo=swift&logoColor=white" alt="Langage principal" />
  <img src="https://img.shields.io/badge/donn%C3%A9es-100%20%25%20sur%20le%20Mac-A447D6" alt="Tout reste sur le Mac" />
  <a href="LICENSE"><img src="https://img.shields.io/github/license/mguyard/Soon?color=A447D6" alt="Licence GPL-3.0" /></a>
</p>
<p align="center">
  <a href="https://github.com/mguyard/Soon/issues?q=is%3Aissue+is%3Aopen+label%3Abug"><img src="https://img.shields.io/github/issues-search/mguyard/Soon?query=is%3Aissue%20is%3Aopen%20label%3Abug&label=bugs%20ouverts&color=d73a4a" alt="Bugs ouverts" /></a>
  <a href="https://github.com/mguyard/Soon/issues"><img src="https://img.shields.io/github/issues/mguyard/Soon?label=tickets" alt="Tickets ouverts" /></a>
  <a href="https://github.com/mguyard/Soon/pulls"><img src="https://img.shields.io/github/issues-pr/mguyard/Soon?label=PR" alt="Pull requests ouvertes" /></a>
  <a href="https://github.com/mguyard/Soon/commits/main"><img src="https://img.shields.io/github/last-commit/mguyard/Soon?label=dernier%20commit" alt="Dernier commit" /></a>
</p>

<p align="center">
  <a href="https://github.com/mguyard/Soon/releases/latest/download/Soon.dmg">
    <img src="https://img.shields.io/badge/T%C3%A9l%C3%A9charger-Soon.dmg-6D55F0?style=for-the-badge&logo=apple&logoColor=white" alt="Télécharger Soon.dmg" />
  </a>
  <br />
  <sub>Dernière version · <a href="https://github.com/mguyard/Soon/releases">Toutes les versions et leurs nouveautés</a></sub>
</p>

---

Soon vit dans la barre des menus. Il affiche le temps avant votre prochaine réunion (**12 min**), jamais son titre : il reste discret quand vous partagez votre écran. Appuyez sur **⌃⌥J** et la réunion s'ouvre dans Teams, Zoom ou Meet. Juste avant le début, une alerte dans le coin de l'écran vous évite de la manquer. Et quand on vous demande vos disponibilités, il copie vos prochains créneaux libres.

Soon lit les calendriers déjà configurés dans l'app Calendrier (Exchange, iCloud, Google…). **Tout reste sur votre Mac** : ni compte ni serveur.

L'interface est disponible en français et en anglais.

## Sommaire

- [Installation](#installation)
- [Premiers pas](#premiers-pas)
- [Fonctionnalités](#fonctionnalités)
- [Raccourcis clavier](#raccourcis-clavier)
- [Réglages](#réglages)
- [Confidentialité](#confidentialité)
- [Dépannage](#dépannage)
- [Mettre à jour ou désinstaller](#mettre-à-jour-ou-désinstaller)
- [Contribuer](#contribuer)

## Installation

**Prérequis :** un Mac avec puce Apple (M1 ou plus récent) sous macOS 27 ou plus récent. Apple Intelligence est facultatif (Réglages Système › Apple Intelligence et Siri) ; sans lui, Soon trouve les liens des réunions avec ses propres règles.

1. [Téléchargez `Soon.dmg`](https://github.com/mguyard/Soon/releases/latest/download/Soon.dmg), ouvrez-le et glissez **Soon** sur le dossier **Applications**.
2. Ouvrez Soon. macOS le bloque la première fois, car l'app n'est pas notarisée par Apple :
   ouvrez **Réglages Système › Confidentialité et sécurité**, descendez jusqu'au message concernant Soon et cliquez sur **Ouvrir quand même**. C'est à faire une seule fois.
3. L'icône de Soon apparaît dans la barre des menus, en haut de l'écran. L'app n'a pas d'icône dans le Dock.

**Avec [Homebrew](https://brew.sh) :**

```bash
brew update                          # met à jour le tap s'il est déjà sur votre Mac (utilisateurs de Recto)
brew tap mguyard/tap
brew trust --cask mguyard/tap/soon   # Homebrew demande d'approuver les casks hors de son dépôt officiel
brew install --cask soon
```

L'étape 2 reste nécessaire au premier lancement.

> [!NOTE]
> Soon est signé, mais pas notarisé par Apple (la notarisation demande un abonnement payant). C'est ce qui provoque l'avertissement au premier lancement.

## Premiers pas

Au premier lancement, Soon affiche une présentation, une page par fonction avec ses réglages principaux et un aperçu :

1. **Bienvenue dans Soon :** ce qu'il fait, avec un aperçu de la barre des menus et de l'agenda.
2. **Accès à Calendrier :** cliquez sur **Autoriser l'accès à Calendrier**, puis confirmez dans la fenêtre de macOS. Soon en a besoin pour trouver vos réunions ; il ne modifie jamais vos évènements. Une fois l'accès autorisé, décochez les calendriers à ignorer (anniversaires, jours fériés…).
3. **Barre des menus :** l'**Affichage**, le temps restant pendant une réunion, et le moment où le décompte apparaît.
4. **Rejoindre :** le raccourci pour rejoindre la prochaine réunion, et les apps natives.
5. **Alertes :** l'alerte avant les réunions, son délai, et son masquage dans les partages d'écran, avec un aperçu et **Afficher une alerte d'essai**.
6. **Disponibilités :** jours et heures de travail, pause déjeuner et durée du rendez-vous, avec vos prochains créneaux disponibles.
7. **Concentration et Intelligence :** la Concentration pendant les réunions, les liens trouvés par Apple Intelligence, le résumé du jour.
8. **Prêt :** **Ouvrir à la connexion** (désactivé par défaut), la recherche automatique des mises à jour, et un rappel des raccourcis.

Les réglages modifiés là s'appliquent aussitôt. Vous pouvez revoir la présentation depuis **Réglages › Général › Présentation**.

Regardez ensuite la barre des menus : l'icône de Soon (une petite carte) affiche le temps avant votre prochaine réunion. Cliquez dessus pour voir l'agenda du jour.

## Fonctionnalités

### Barre des menus

Quatre modes d'affichage, dans **Réglages › Barre des menus › Affichage** :

| Mode | Exemple |
|---|---|
| **Décompte seul** (par défaut) | `12 min` |
| **Décompte et titre** | `12 min · Comité de pilotage…` |
| **Icône seule** | l'icône seule |
| **Heure de début** | `14:30` (12 ou 24 h, selon macOS) |

- **Discret par défaut :** dans le mode par défaut, le titre de la réunion n'apparaît jamais dans la barre des menus : il reste hors des partages d'écran. Survolez l'icône pour le voir : `Prochaine : Comité de pilotage sécurité à 14:30 (Teams)`, suivi du résumé du jour.
- **maint.** s'affiche à l'heure de début, et pendant les 5 minutes qui suivent le début d'une réunion. Les minutes sont toujours arrondies au-dessus : à 30 secondes du début, Soon affiche `1 min`.
- **Pendant une réunion, afficher le temps restant** (désactivé par défaut) : `reste 18 min`, avec une petite icône « lecture », sauf si la réunion suivante commence dans les 5 minutes.
- **Afficher le décompte** seulement quand la prochaine réunion est assez proche : de 1 à 24 heures avant (12 heures par défaut). Seules les réunions du jour comptent : le soir, la réunion de demain matin apparaît à partir de minuit. Au-delà, ou quand il n'y a plus de réunion aujourd'hui, l'icône montre un point vide.
- En mode **Décompte et titre**, le titre est raccourci à 10 à 40 caractères (20 par défaut).
- Les chiffres ont une largeur fixe : l'élément ne bouge pas quand les minutes changent.

L'icône est une petite carte, en quatre variantes : un titre et une barre presque pleine (une réunion arrive), le titre seul (plus rien), une carte pleine (temps restant de la réunion en cours) et un point d'exclamation (l'accès à Calendrier manque).

### Rejoindre une réunion

Un clic sur une réunion du menu, le bouton **Rejoindre** de l'alerte ou le raccourci clavier ouvre la réunion :

- **Dans l'app** quand elle est installée : Teams et Zoom (avec le mot de passe de la réunion), et Webex. À désactiver avec **Ouvrir dans l'app native si possible** dans **Réglages › Rejoindre**.
- **Sinon dans votre navigateur**, ou dans le navigateur choisi dans **Ouvrir les réunions web dans**.
- **Sans lien**, l'évènement s'ouvre dans Calendrier.

Soon cherche le lien dans l'URL de l'évènement, puis dans son lieu, puis dans ses notes. Il comprend les invitations d'Outlook et d'Exchange, y compris en HTML et quand les liens sont cachés derrière une redirection de sécurité (Microsoft Safe Links, Proofpoint), même dans une invitation transférée plusieurs fois. Les liens vers les options de la réunion, les pages d'aide ou les téléchargements sont ignorés.

Services reconnus : Microsoft Teams, Zoom, Google Meet, Webex, huddles Slack, FaceTime, GoTo Meeting, Whereby, Jitsi et Amazon Chime.

**Quelle réunion ?** La suivante si elle commence dans les 5 minutes, sinon celle en cours si elle a un lien, sinon la suivante. S'il n'y a rien à rejoindre, Soon émet un bip et affiche **Aucune réunion à rejoindre** sous son icône.

### Alerte avant une réunion

Juste avant une réunion (1 minute par défaut), une alerte s'affiche en haut à droite de l'écran, comme une notification, au-dessus de toutes les apps, même en plein écran. C'est une carte Liquid Glass qui suit l'apparence de votre Mac (clair ou sombre, transparence réduite, contraste augmenté). Elle montre le titre, l'horaire, le service, le nombre de participants et un décompte à la seconde ; **Maintenant** à l'heure de début, puis, à partir d'une minute après le début, **Commencée depuis 1:23**, en orange. Contrairement à une notification, elle reste jusqu'à votre réponse, ou jusqu'à son retrait (5 minutes après le début par défaut).

L'alerte ne prend jamais le clavier : votre frappe n'est jamais interrompue. Cliquez dessus pour utiliser les touches ci-dessous, ou rejoignez avec le raccourci global.

| Bouton | Touche | Action |
|---|---|---|
| **Rejoindre** | ↩ | Rejoint la réunion et ferme l'alerte. |
| **Plus tard (2 min)** | ⌘S | Réaffiche l'alerte plus tard. Le menu à côté propose 1, 2 ou 5 minutes. Pas au-delà du retrait de l'alerte. |
| **×** (en haut à droite) | Échap | Ignore l'alerte, qui ne reviendra pas pour cette réunion. |

- Chaque réunion a sa propre alerte, même quand plusieurs commencent en même temps. Les alertes s'empilent dans le coin, comme les notifications : une alerte laissée sans réponse ne retarde jamais la suivante, et quand l'une part, les autres remontent.
- Si le Mac était en veille à l'heure de l'alerte, elle s'affiche au réveil, tant que l'alerte serait encore affichée (moins de 5 minutes après le début par défaut).
- Sans réponse, l'alerte se retire 5 minutes après le début, et toujours au plus tard à la fin de la réunion. Dans **Réglages › Alertes › Retirer l'alerte** : de 1 à 30 minutes après le début, ou **Jamais** (elle reste jusqu'à votre réponse ; jusqu'à la fin de la réunion, elle peut encore être reportée et s'affiche au réveil du Mac).
- **Masquer l'alerte dans les partages d'écran** (activé par défaut) : vous la voyez ; ceux qui regardent votre écran, non. Certaines apps de partage capturent l'écran d'une façon qui ignore ce réglage : vérifiez avec la vôtre avant de vous y fier.
- Dans **Réglages › Alertes** : le délai (à l'heure de début, ou 1 à 10 minutes avant), le moment de son retrait, le report par défaut, tous les écrans ou l'écran principal seulement, le son d'alerte, les alertes réservées aux réunions avec un lien de visio, et les calendriers qui déclenchent une alerte. **Afficher une alerte d'essai** montre à quoi elle ressemble : deux alertes pour des réunions fictives, à quelques secondes d'intervalle.

### Menu de l'agenda

Un clic sur l'icône ouvre l'agenda du jour :

- le **résumé du jour** en première ligne : `6 réunions · 4 h 30 · 3 d'affilée 10:00–13:00 · libre 15:00–16:00` ;
- **En cours**, puis **À venir** : chaque réunion avec la couleur de son calendrier, son horaire, son titre et son service (`—` sans lien) ;
- **Plus tôt aujourd'hui** (sous-menu) et **Demain** (sous-menu), que vous pouvez masquer dans **Réglages › Barre des menus** ;
- **Créneaux disponibles** (sous-menu) : vos trois prochains créneaux libres, voir plus bas ;
- **Réglages…** et **Quitter Soon**.

Cliquez sur une réunion pour la rejoindre. Avec **⌥**, elle s'ouvre dans Calendrier. Un **✦** à côté du service signale un lien trouvé par Apple Intelligence.

### Créneaux disponibles

Quand on vous demande vos disponibilités, ouvrez **Créneaux disponibles** dans le menu : vos trois prochains créneaux libres sur les deux semaines à venir (1 heure par défaut). Cliquez sur un créneau pour le copier, ou sur **Copier les 3 créneaux**. Le texte copié donne la date complète, prêt à coller dans un message :

```
• Mardi 1 décembre, 10:00–11:00
• Mardi 1 décembre, 14:30–15:30
• Mercredi 2 décembre, 9:00–10:00
```

Les créneaux suivent vos jours et heures de travail et évitent la pause déjeuner. Les évènements des calendriers cochés occupent le temps, sauf ceux refusés ou marqués « disponible » ; un évènement sur la journée entière ne compte que s'il est marqué « absent ». Les créneaux commencent à l'heure ou à la demie.

Dans **Réglages › Disponibilités** : jours travaillés, heures de travail (9:00–18:00 par défaut, du lundi au vendredi), pause déjeuner (12:00–13:30 par défaut), durée du rendez-vous (15 minutes à 2 heures), marge autour des évènements, délai avant le premier créneau (1 heure par défaut) et leur répartition : un par demi-journée (le matin s'arrête au début de la pause déjeuner) ou un par jour. Un raccourci clavier peut aussi les copier (aucun par défaut).

### Calendriers et filtres

Dans **Réglages › Calendriers**, cochez les calendriers utilisés par Soon, groupés par compte. Les nouveaux calendriers sont utilisés aussitôt, sauf si vous désactivez **Activer automatiquement les nouveaux calendriers**.

| Évènements à masquer | Par défaut |
|---|---|
| Évènements sur la journée | masqués |
| Évènements refusés | masqués |
| Évènements sans réponse de ma part | affichés |
| Évènements « peut-être » | affichés |
| Évènements marqués « Disponible » | masqués |
| Évènements sans participants (créneaux personnels, temps de concentration) | affichés |
| Évènements sans lien de visio | affichés |

**Titres à exclure :** des mots séparés par des virgules (`Déjeuner, Focus, Absent`), sans tenir compte des majuscules ni des accents.

Les évènements masqués sont ignorés partout : barre des menus, agenda, alertes, Concentration, raccourci et résumé du jour.

Les évènements de 24 heures ou plus, même avec des heures (un congrès, un voyage), comptent comme des évènements sur la journée : ils s'affichent dans **Toute la journée**, chaque jour, sans décompte, alerte ni Concentration. Ils occupent toujours le temps des créneaux disponibles.

### Concentration pendant les réunions

macOS ne laisse pas les apps changer de mode de Concentration : Soon lance à la place deux de vos raccourcis, l'un au début et l'autre à la fin des réunions.

1. Dans l'app Raccourcis, créez un raccourci avec l'action **Définir la concentration** : Ne pas déranger (ou une autre Concentration), activée jusqu'à désactivation. Puis un second qui la désactive.
2. Dans **Réglages › Concentration**, activez **Lancer des raccourcis au début et à la fin des réunions**, puis choisissez chaque raccourci (**Actualiser la liste** s'ils n'apparaissent pas). **Créer ces raccourcis** rappelle ces étapes.

Entre deux réunions qui s'enchaînent à moins de 2 minutes, la Concentration reste activée. Elle suit l'horaire des réunions, même si vous ignorez l'alerte ou ne rejoignez pas. Par défaut, seules les réunions avec un lien de visio comptent. Si un raccourci échoue, l'erreur s'affiche dans **Réglages › Concentration**.

### Apple Intelligence

Quand Soon ne trouve aucun lien avec ses propres règles (un lien perdu dans un long texte, un service inconnu), Apple Intelligence peut le chercher dans l'invitation, sur votre Mac. À activer ou désactiver avec **Trouver les liens de réunion quand la détection échoue**, dans **Réglages › Intelligence**.

- **Garde-fou :** un lien proposé par le modèle n'est retenu que s'il figure mot pour mot dans l'invitation. Soon n'invente rien.
- Seules les réunions des prochaines 24 heures sans lien sont lues, une à la fois, en arrière-plan. Le résultat est gardé 7 jours : un évènement inchangé n'est jamais relu.
- Sans Apple Intelligence (Mac non compatible, désactivé, modèle en téléchargement), le réglage explique pourquoi, et Soon fonctionne sans.

### Résumé du jour

**Afficher le résumé du jour** (activé par défaut) affiche, en haut du menu et dans la bulle d'aide de l'icône : le nombre de réunions, le temps passé en réunion (deux réunions qui se chevauchent ne comptent qu'une fois), la plus longue suite de réunions (3 ou plus, ou 2 heures ou plus, séparées de 5 minutes au plus) et le plus grand créneau libre restant dans vos heures de travail (**Réglages › Disponibilités**).

Avec **Résumé en phrase**, Apple Intelligence écrit une phrase à partir de ces chiffres seulement, jamais du contenu des réunions.

## Raccourcis clavier

| Action | Raccourci par défaut |
|---|---|
| Rejoindre la prochaine réunion | **⌃⌥J** |
| Ouvrir le menu de Soon | aucun |
| Copier les prochains créneaux disponibles | aucun |

Vous pouvez les changer ou les effacer dans **Réglages › Rejoindre**. Ils fonctionnent depuis n'importe quelle app.

Dans l'alerte, une fois cliquée : **↩** rejoint, **⌘S** reporte, **Échap** ignore.

## Réglages

La fenêtre de réglages a une barre latérale, une section par thème :

| Section | Ce que vous y réglez |
|---|---|
| **Général** | Ouverture à la connexion, langue de l'interface (français ou anglais), présentation, accès à Calendrier. |
| **Barre des menus** | Affichage, longueur du titre, icône, temps restant, moment où le décompte apparaît, réunions passées et demain dans le menu. Un aperçu montre le résultat. |
| **Calendriers** | Les calendriers utilisés, les nouveaux calendriers, les évènements à masquer, les titres à exclure. |
| **Disponibilités** | Jours et heures de travail, pause déjeuner, et les créneaux disponibles (durée, marge autour des évènements, délai avant le premier créneau). |
| **Rejoindre** | Apps natives, navigateur des réunions web, raccourcis clavier. |
| **Alertes** | L'alerte avant les réunions et ses options, calendrier par calendrier. |
| **Concentration** | Les raccourcis lancés au début et à la fin des réunions. |
| **Intelligence** | Apple Intelligence et le résumé du jour. |
| **À propos** | La version installée, les nouvelles versions et la recherche automatique des mises à jour. |

## Confidentialité

- **Tout reste sur votre Mac.** Soon lit vos évènements grâce à l'accès à Calendrier que vous lui accordez, et ne les modifie jamais. Ni compte, ni serveur, ni statistiques.
- **Réseau : un seul usage, rien d'autre.** La recherche des mises à jour lit la liste publique des versions de Soon sur GitHub, au lancement puis au plus une fois par jour, quand vous ouvrez le menu ou les réglages. Rien n'est envoyé à part la requête elle-même. Désactivable dans **Réglages › À propos**.
- **Apple Intelligence** fonctionne sur le Mac. Il ne lit que le texte de l'invitation (recherche de lien), ou que les chiffres de la journée (résumé en phrase).
- **Discret :** avec les réglages par défaut, le titre des réunions n'apparaît jamais dans la barre des menus, et l'alerte est masquée dans les partages d'écran.
- **Rien en clair dans les journaux :** titres, notes et liens des réunions ne sont jamais écrits en clair dans le journal du système.
- **Sobre :** au repos, Soon met à jour son décompte une fois par minute, et ne se réveille que pour la prochaine alerte ou le prochain changement de Concentration.

## Dépannage

<details>
<summary><strong>Pas de décompte dans la barre des menus</strong></summary>

- Un point d'exclamation sur l'icône : Soon n'a pas accès à Calendrier. Autorisez-le dans **Réglages Système › Confidentialité et sécurité › Calendriers**, ou depuis **Réglages › Général**.
- Une carte sans barre : plus aucune réunion aujourd'hui dans la fenêtre du décompte. Vérifiez **Afficher le décompte** dans **Réglages › Barre des menus** (12 h avant par défaut).
- La réunion manque aussi dans le menu : son calendrier est peut-être décoché, ou un filtre la masque (refusée, « Disponible », sur la journée…) dans **Réglages › Calendriers**.
- Le mode **Icône seule** n'affiche aucun texte : choisissez un autre **Affichage**.
</details>

<details>
<summary><strong>Le lien de la réunion n'est pas trouvé</strong></summary>

Vérifiez que le lien figure dans l'URL, le lieu ou les notes de l'évènement dans Calendrier. Certains services ne sont pas encore reconnus : [ouvrez un ticket](https://github.com/mguyard/Soon/issues/new/choose) avec le texte de l'invitation, **anonymisé** (même structure, noms, liens et identifiants de réunion inventés). En attendant, Apple Intelligence peut le trouver s'il est disponible.
</details>

<details>
<summary><strong>Teams s'ouvre dans le navigateur</strong></summary>

Vérifiez que **Ouvrir dans l'app native si possible** est activé dans **Réglages › Rejoindre** et que Microsoft Teams est installé. Seuls les liens de la forme `teams.microsoft.com/l/meetup-join/…` s'ouvrent directement dans l'app ; les autres passent par le navigateur, qui propose alors l'app.
</details>

<details>
<summary><strong>L'alerte ne s'affiche pas au-dessus d'une présentation</strong></summary>

L'alerte s'affiche au-dessus des apps en plein écran, en haut à droite. Certains modes de présentation (Keynote, PowerPoint) verrouillent l'écran d'une façon qui peut la masquer : essayez avec **Afficher une alerte d'essai** avant une présentation importante.
</details>

<details>
<summary><strong>L'alerte est visible dans le partage d'écran</strong></summary>

Vérifiez **Masquer l'alerte dans les partages d'écran** dans **Réglages › Alertes**. Certaines apps de partage capturent l'écran d'une façon qui ignore ce réglage ; dans ce cas, partagez une fenêtre plutôt que l'écran entier.
</details>

<details>
<summary><strong>Le raccourci de Concentration ne se lance pas</strong></summary>

Cliquez sur **Actualiser la liste** dans **Réglages › Concentration**, puis choisissez de nouveau les raccourcis (un raccourci renommé n'est plus retrouvé). Lancez le raccourci une fois dans l'app Raccourcis pour vérifier qu'il fonctionne. La dernière erreur s'affiche dans **Réglages › Concentration**.
</details>

<details>
<summary><strong>macOS refuse d'ouvrir Soon</strong></summary>

Ouvrez **Réglages Système › Confidentialité et sécurité**, descendez jusqu'au message concernant Soon et cliquez sur **Ouvrir quand même**.
</details>

Autre chose ? [Ouvrez un ticket](https://github.com/mguyard/Soon/issues/new/choose).

## Mettre à jour ou désinstaller

**Mettre à jour :** avec Homebrew, lancez `brew update && brew upgrade`. Sinon, téléchargez la [dernière version](https://github.com/mguyard/Soon/releases/latest/download/Soon.dmg), quittez Soon (menu › **Quitter Soon**) et remplacez l'app dans Applications. Quand une nouvelle version sort, le menu de Soon l'annonce : cliquez sur cette ligne pour ouvrir **Réglages › À propos**, qui propose de la télécharger (ou, si vous avez installé avec Homebrew, la commande `brew update && brew upgrade soon`, avec un bouton pour la copier).

**Désinstaller :**

1. Dans les réglages de Soon, décochez **Ouvrir à la connexion**, puis quittez Soon.
2. Avec Homebrew, lancez `brew uninstall --cask soon`. Sinon, mettez `Soon.app` à la corbeille.
3. Retirez Soon de **Réglages Système › Confidentialité et sécurité › Calendriers**.
4. Pour effacer aussi ses réglages et les liens trouvés par Apple Intelligence, lancez dans le Terminal :
   ```bash
   defaults delete com.mguyard.soon
   rm -rf ~/Library/Application\ Support/com.mguyard.soon
   ```

Vos évènements restent dans Calendrier.

## Contribuer

Les signalements de bugs et les idées sont les bienvenus : [ouvrir un ticket](https://github.com/mguyard/Soon/issues/new/choose), en français ou en anglais. Pour compiler l'app ou proposer une modification, lisez le [guide de contribution](CONTRIBUTING.md) (en anglais). Les échanges suivent le [code de conduite](CODE_OF_CONDUCT.md).

## Licence

Soon est distribué sous licence [GNU GPL v3](LICENSE).
