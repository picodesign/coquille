# Contribuer à Coquille

## Avant d'ouvrir une demande de fusion

1. `swift test` passe
2. `./build.sh` compile sans avertissement
3. Si l'interface change, joins les planches avant et après (`--snapshot`, voir le README)

Pour un changement de fond, ouvre d'abord un ticket qui décrit le besoin.

## Ce que le projet cherche à rester

- **Petit.** Aucune dépendance. Une bibliothèque de plus demande une bonne raison.
- **Natif.** Les composants et les couleurs de macOS d'abord. Le bleu de la marque ne sert qu'à signaler une correction et à porter l'action principale.
- **Discret avec les textes.** Rien ne part ailleurs que chez le fournisseur choisi. Pas de statistiques, pas de journal de textes.
- **Ouvert sur le modèle.** Les modèles sont lus chez le fournisseur. N'en écris pas la liste en dur.

## Le code

- Identifiants en anglais, commentaires en français.
- Un commentaire dit pourquoi, pas ce que fait la ligne.
- Un fichier par rôle. Le tableau du README dit où ranger.
- Toute logique qui ne dépend pas de l'écran mérite un test dans `Tests/CoquilleTests/`.

## Les textes de l'interface

Ils suivent `docs/regles-ecriture.md`. En bref : tutoiement, pas de point final sur une phrase seule, un bouton est un verbe, un message d'erreur dit ce qui a échoué puis quoi faire.

## Les langues

La phrase française est la clé : `L("Copier")` dans le code, une ligne par phrase dans `Localization/<langue>.lproj/Localizable.strings`. Une phrase ajoutée ou modifiée demande sa ligne dans chaque langue, `swift test` dit laquelle manque.

Pour ajouter une langue, copie `Localization/en.lproj` sous le code de la langue et traduis la partie droite. Garde les `%@` et `%ld` dans le même ordre, le tutoiement ou son équivalent, et les noms que macOS donne à ses réglages dans cette langue.

## Signaler un problème

Indique la version de macOS, le moteur utilisé (abonnement ou fournisseur de la clé) et le message affiché. Ne colle pas ta clé ni un texte privé.
