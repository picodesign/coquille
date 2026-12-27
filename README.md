<p align="center">
  <img src="docs/icone.png" width="128" height="128" alt="Icône de Coquille : un coquillage blanc sur fond bleu">
</p>

<h1 align="center">Coquille</h1>

<p align="center">
  Coquille corrige le texte sélectionné dans n'importe quelle app du Mac.<br>
  Elle vit dans la barre des menus.
</p>

<p align="center">
  <strong>Français</strong> · <a href="README.en.md">English</a>
</p>

![Un message avec des fautes est sélectionné, le raccourci ouvre Coquille, la correction remplace le texte](docs/geste.gif)

## Le geste

1. Sélectionne un texte dans Mail, Messages, Slack ou ailleurs
2. Appuie sur `⌃` `` ` ``
3. Relis la correction, puis `↩` pour remplacer la sélection

Les mots corrigés sont en bleu. Un clic sur l'un d'eux affiche la règle de grammaire et sa source. La touche `A` montre les fautes barrées à côté des corrections, `⇥` passe de Corriger à Reformuler.

La touche `` ` `` est celle d'un clavier américain. Coquille affiche le nom de la touche de ton clavier dans son menu et ses réglages.

Tous les raccourcis se changent dans les réglages, le raccourci d'appel comme les touches de la fenêtre : clique sur une touche, puis tape celle que tu veux.

![La fenêtre de correction, avec la règle affichée sous un mot corrigé](docs/panneau.png)

## L'IA qui relit

Coquille ne fournit pas de modèle. Elle se branche sur celui que tu choisis.

| Moteur | Ce qu'il faut |
|---|---|
| Abonnement Claude | Claude Code installé et connecté |
| Clé d'un fournisseur | Une clé chez Anthropic, Google, OpenAI, Mistral ou Moonshot |

Avec une clé, Coquille lit la liste des modèles du fournisseur et en conseille un rapide. Le choix reste libre, y compris un identifiant tapé à la main.

## Langues

L'interface existe en français, anglais, espagnol, allemand, italien et portugais du Brésil. Elle suit la langue du Mac, et passe en anglais si la tienne n'y est pas. Pour en choisir une autre : Réglages Système, Général, Langue et région, Applications.

Coquille corrige un texte dans sa propre langue, quelle que soit celle de l'interface. La règle d'une correction s'explique dans la langue de l'interface.

Les traductions ont été écrites et relues par une IA, pas encore par des personnes dont c'est la langue. Une tournure maladroite se corrige dans `Localization/`.

## Tes textes

- Le texte sélectionné part chez le fournisseur choisi, et nulle part ailleurs.
- La clé est rangée dans le trousseau du Mac.
- Coquille ne garde aucun texte et n'envoie aucune statistique.
- La règle d'une correction n'est demandée qu'au clic.

Les règles et leurs sources sont écrites par le modèle. Elles peuvent être fausses : vérifie-les avant de les citer.

## État du projet

L'app fonctionne et sert tous les jours à son auteur. Elle n'est pas encore distribuée sous forme d'app signée : il faut la compiler.

Ce qui manque :
- un modèle installé sur le Mac, sans compte ni clé
- des réglages de correction (mots à ne jamais toucher, ton)
- un historique des dernières corrections
- une signature de développeur Apple

Seuls l'abonnement Claude et la clé Google ont servi à de vraies corrections. Les clés Anthropic, OpenAI, Mistral et Moonshot n'ont pas été essayées : ces fournisseurs répondent à l'adresse prévue, sans plus.

## Installer depuis le code

Il faut macOS 14 ou plus récent, et Xcode 26 pour compiler.

```sh
git clone https://github.com/picodesign/coquille.git
cd coquille
./build.sh
```

Le script compile l'app et l'installe dans `/Applications/Coquille.app`. Au premier lancement, l'accueil demande l'autorisation Accessibilité, qui sert à copier la sélection et à coller la correction.

La signature est provisoire. Après chaque compilation, macOS redemande l'autorisation Accessibilité et l'accès au trousseau.

## Le code

Un paquet Swift sans dépendance : SwiftUI et AppKit, environ 2 400 lignes.

| Fichier de `Sources/Coquille/` | Rôle |
|---|---|
| `AppDelegate.swift` | Menu, raccourci global, fenêtres, copier et coller |
| `Session.swift` | État d'une correction, règle demandée au clic |
| `Mode.swift` | Corriger et Reformuler, avec la consigne donnée au modèle |
| `Diff.swift` | Comparaison mot à mot entre le texte d'origine et le texte corrigé |
| `ClaudeCode.swift` | Moteur par abonnement Claude |
| `Provider.swift`, `API.swift` | Fournisseurs et appels HTTP |
| `Keychain.swift` | Clé dans le trousseau |
| `Engine.swift` | Moteur choisi et vérification de la clé |
| `PanelView.swift` | Fenêtre de correction |
| `Welcome.swift` | Accueil du premier lancement |
| `Settings.swift`, `KeyRows.swift` | Réglages |
| `Shortcuts.swift`, `Keys.swift` | Raccourcis et dessin des touches |
| `Language.swift` | Textes de l'interface dans la langue du Mac |
| `Layout.swift` | Place des lettres selon la disposition du clavier |
| `Brand.swift`, `Logotype.swift`, `Motion.swift` | Couleurs, emblème, animations |
| `Pasteboard.swift` | Presse-papiers et frappes simulées |
| `Snapshot.swift` | Planches de contrôle |

Les traductions sont dans `Localization/`, un dossier par langue.

## Tester

```sh
swift test
```

Les tests couvrent la comparaison de textes, le découpage de la règle et de sa source, le choix du modèle conseillé, les messages d'erreur, la disposition du clavier et les traductions. L'interface se contrôle en images :

```sh
/Applications/Coquille.app/Contents/MacOS/Coquille --snapshot planches
/Applications/Coquille.app/Contents/MacOS/Coquille --snapshot planches --accueil
```

Ces commandes rendent chaque état de l'app en PNG, en clair et en sombre. `--demo`, `--accueil` et `--reglages` ouvrent une fenêtre précise. Ajoute `-AppleLanguages "(de)"` à la fin pour voir une autre langue.

À chaque demande de fusion, GitHub lance les tests, compile l'app et joint les planches dans toutes les langues.

## Contribuer

Voir `CONTRIBUTING.md`. Les textes de l'interface suivent `docs/regles-ecriture.md`.

## Crédits

Développement : Pico Design. Conception graphique : Luporosso.

## Licence

Le code est publié sous licence GPL version 3, voir `LICENSE`. Toute version modifiée et redistribuée doit publier son code sous la même licence.

Le nom Coquille, son emblème et son icône ne sont pas couverts par cette licence. Une version modifiée doit porter un autre nom et une autre icône.

La police Rubik est distribuée sous licence SIL Open Font License, voir `fonts/OFL-Rubik.txt`.

© 2026 Pico Design (développement), Luporosso (conception graphique)
