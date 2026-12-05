# EMSI Connect — TP6-1 Firebase

Le projet Flutter est relié à `emsi-connect-firebase-b0b82` sur Android et Web. Il utilise Firebase Authentication pour la connexion par email et Cloud Firestore pour « Mes tâches ». Les [règles Firestore](firestore.rules) limitent l’accès aux tâches de chaque compte.

```powershell
$env:Path += ';C:\flutter\bin'
$env:FLUTTER_WINDOWS = 'false'
flutter pub get
flutter analyze
flutter test
flutter run -d edge
```

Pour Android, utiliser l’identifiant du téléphone ou de l’émulateur affiché par `flutter devices` à la place de `edge`.

## Documentation de l’ancienne variante EMSI Planner

Version 2.0 : un menu latéral ouvre trois espaces distincts.

- **Planning exams** : les dix matières du planning fourni, avec un contrôle et un examen final visibles sur chaque carte, chacun avec sa case à cocher. Les formations CrossKnowledge 1/2/3 et Oracle ont un suivi séparé. Les dates exactes non annoncées restent à préciser ; les contrôles sont indiqués dans la semaine du 23 novembre 2026. Les étapes supplémentaires du fichier Excel restent dans « À prévoir ».
- **Daily tasks** : cinq tâches par date locale, tirées de la liste complète de 500 tâches fournie par l’utilisateur. Les catégories sont variées tant que le stock le permet. Chaque numéro n’est réutilisé qu’après épuisement du cycle de 500 tâches. Les cinq choix et les cases cochées restent stables toute la journée, y compris après fermeture. Le changement de jour est vérifié à la reprise et toutes les 30 secondes lorsque l’application reste ouverte. Un historique des jours précédents et une bibliothèque consultable des 500 idées sont disponibles.
- **My plan** : ajout, modification, suppression confirmée, notes, catégories, échéances, priorités et cases à cocher. Les actions Monter/Descendre permettent de définir un ordre personnel.

Les tâches sont des suggestions à réaliser soi-même : l’application n’exécute aucune action pour le compte de l’utilisateur. La liste originale est conservée, y compris ses éventuels doublons de texte.

## Données et mise à jour

Stockage local dans Android SharedPreferences, sans compte ni serveur. La mise à jour conserve l’identifiant Android et la signature de développement du projet pour permettre l’installation par-dessus la première version. La migration conserve les statuts et les tâches personnelles de cette version. Les anciens 28 novembre utilisés comme fin de période provisoire ne sont plus affichés comme un jour d’examen confirmé. Les autres dates personnelles restent conservées.

Installer la mise à jour sans désinstaller l’ancienne application pour conserver ses données. Désinstaller l’application efface les données locales. Une erreur de chargement bloque l’écriture plutôt que d’écraser des données illisibles ; une erreur de sauvegarde reste visible et peut être retentée.

## Compiler et vérifier

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

L’APK est dans `build/app/outputs/flutter-apk/app-release.apk`. La version minimale Android est API 26, soit Android 8.0.

Les tests couvrent la liste de 500 tâches, la migration de la première version, un cycle de 100 jours sans répétition de numéro, la restauration des checks, le changement de jour, l’échec de sauvegarde et la protection des données illisibles. Les parcours d’interface couvrent le menu, les checks d’examen et du jour, l’ajout personnel ainsi qu’un écran compact avec texte agrandi. Des rendus de test sont disponibles dans `outputs/previews` ; aucun test sur téléphone physique n’a été effectué dans cet environnement.

La signature de développement convient à l’installation personnelle ; une publication en magasin nécessite une signature de production.
