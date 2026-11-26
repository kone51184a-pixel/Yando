# Brancher Firebase (app passager)

Le code Firebase est prêt (`lib/data/firebase/`) mais **désactivé par défaut** : tant que le projet
Firebase n'existe pas, l'app tourne sur des données fictives.

## Basculer

| Commande | Effet |
|---|---|
| `flutter run` | données fictives (défaut) |
| `flutter run --dart-define=USE_FAKE_DATA=false` | Firebase réel |
| `flutter run --dart-define=USE_FAKE_DATA=false --dart-define=USE_FIREBASE_EMULATOR=true` | émulateurs locaux (`demo-vtc-bamako`, hôte `10.0.2.2`) |

Le choix se fait dans `lib/data/providers.dart` ; les écrans ne changent pas.

## Quand le projet Firebase existera

1. Console Firebase : ajouter l'app Android `com.yando.yando_passager`, activer **Authentication → Téléphone**,
   ajouter les empreintes SHA-1/SHA-256 (obligatoire pour le SMS).
2. Télécharger `google-services.json` dans `android/app/` (**ne pas le committer**, déjà dans `.gitignore`).
3. Ajouter le plugin Gradle `com.google.gms.google-services` (le plugin n'est volontairement pas encore
   ajouté : sans le fichier, le build échouerait).
4. Lancer avec `--dart-define=USE_FAKE_DATA=false`, ou changer le défaut dans `lib/data/data_mode.dart`.
5. Déployer les règles et index (`backend/`), puis tester avec un vrai numéro.

## Points à décider avant la mise en service

- **Code SMS à 6 chiffres** : Firebase envoie 6 chiffres ; l'écran de vérification attend 4 (`_codeLength`
  dans `verify_screen.dart`). À valider avec Ali et le designer.
- **Nom du passager** : `users/{uid}.name` est créé à « Passager » ; aucun écran de saisie n'existe.
- **Mauvais code** : le dépôt lève `InvalidCodeException`, mais l'écran affiche encore le message réseau
  (la chaîne `S.codeWrong` est prête).
- **Jeton de notification** : `getToken()` (déprécié) est conservé car le backend attend un token FCM.
