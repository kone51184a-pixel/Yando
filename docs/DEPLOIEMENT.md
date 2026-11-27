# Mettre Yando en ligne (Firebase) — guide pas à pas

Ce guide est écrit pour quelqu'un qui n'a jamais déployé Firebase. Suivez les étapes **dans l'ordre**.
Les commandes se tapent dans un terminal (PowerShell ou Git Bash) ; les `<mots entre chevrons>` sont à remplacer.

> Rappel : on ne met **jamais** dans Git le fichier `google-services.json`, une clé de compte de service
> (`*.json` téléchargé depuis Google Cloud) ni un fichier `.env`. Ils sont déjà dans les `.gitignore`,
> mais vérifiez toujours avec `git status` avant un commit.

---

## 0. Ce qui est déjà dans le dépôt, et ce qui manque

| Fichier | État | Remarque |
|---|---|---|
| `firebase.json` (racine) | **présent** | Déclare : fonctions (`backend/functions`), règles et index Firestore, règles de la base temps réel, règles Storage, émulateurs. |
| `.firebaserc` (racine) | **présent mais à changer** | Il contient `"default": "demo-vtc-bamako"`, un projet **de démonstration** (pour les émulateurs). On ne peut pas déployer dessus : il faut le remplacer par votre vrai projet (étape 3). |
| `backend/firestore.rules`, `firestore.indexes.json`, `database.rules.json`, `storage.rules` | présents | Rien à créer. |
| `backend/seed/*.json` (tarifs, config, repères) | présents | Chargés par `npm run seed` (étape 7). |
| `backend/functions/.env` | **absent (normal)** | À créer à partir de `.env.example` (étape 5). Jamais commité. |
| `mobile/android/app/google-services.json` | **absent (normal)** | Téléchargé depuis Firebase (étape 9). Jamais commité. |
| `chauffeur/android/app/google-services.json` | **absent (normal)** | Idem. |
| Section `hosting` dans `firebase.json` | **absente** | Le tableau de bord admin (`admin-dashboard/`) **ne peut pas encore être mis en ligne** par `firebase deploy` : il faudra ajouter une section `hosting` (dossier `admin-dashboard/dist`). Voir l'étape 10. |

---

## 1. Installer les outils (une seule fois)

1. **Node.js 22** : https://nodejs.org (la version « 22 », pas plus récente : les fonctions sont déclarées pour Node 22).
2. **Firebase CLI** :
   ```
   npm install -g firebase-tools
   firebase --version
   ```
3. **Java** (seulement pour les émulateurs de test, pas pour le déploiement).
4. **Flutter** pour les apps (déjà installé sur votre machine).

## 2. Créer le projet Firebase (dans le navigateur)

1. Allez sur https://console.firebase.google.com et cliquez sur **Ajouter un projet**. Donnez un nom (par exemple `yando-express`).
   Notez l'**identifiant du projet** (Project ID) : c'est lui qu'on utilisera (`yando-express-xxxx`).
2. **Passez le projet au forfait Blaze** (paiement à l'usage) : *Paramètres ⚙ → Utilisation et facturation*.
   C'est **obligatoire** pour déployer les Cloud Functions. L'usage d'un petit projet reste généralement dans le palier gratuit,
   mais une carte bancaire est demandée. Mettez une **alerte de budget** (ex. 10 $).
3. Activez chaque service dans le menu de gauche :
   - **Authentication → Méthode de connexion → Téléphone** : *activer*.
   - **Firestore Database → Créer une base de données** : mode *production*, région **`eur3` (Europe)** ou `europe-west1`.
   - **Realtime Database → Créer une base de données** : mode *verrouillé* (nos règles la protègent), région la plus proche (`europe-west1`).
   - **Storage → Commencer** : mode *production*, même région.
4. (Recommandé) *Authentication → Paramètres → Numéros de téléphone de test* : ajoutez 1 ou 2 numéros avec un code fixe
   pour tester sans consommer de SMS.

## 3. Se connecter et choisir le projet

Dans un terminal, à la **racine du dépôt** (le dossier qui contient `firebase.json`) :

```
firebase login
firebase projects:list
firebase use --add
```

`firebase use --add` vous demande de choisir votre projet puis un alias : tapez `default`. Cela **remplace** le
projet `demo-vtc-bamako` du fichier `.firebaserc`. Vérifiez :

```
firebase use
```
Doit afficher l'identifiant de **votre** projet.

## 4. Installer les dépendances des fonctions

```
cd backend/functions
npm install
cd ../..
```

## 5. Réglages secrets des fonctions

```
cd backend/functions
copy .env.example .env        # PowerShell : copy ; Git Bash : cp .env.example .env
```
Ouvrez `.env` et remplissez :
- `OSRM_URL` : service de calcul d'itinéraire (la valeur par défaut convient pour tester ; pour un vrai lancement, prévoyez votre propre serveur).
- `MOBILE_MONEY_WEBHOOK_SECRET` : une longue chaîne aléatoire (inutile tant que Mobile Money est désactivé, mais à changer).
- `ENFORCE_APP_CHECK` : laissez `false` tant que App Check n'est pas configuré dans les apps.

Le fichier `.env` n'est **jamais** commité.

## 6. Déployer (dans cet ordre)

À la racine du dépôt :

```
firebase deploy --only firestore:rules,firestore:indexes
firebase deploy --only database
firebase deploy --only storage
firebase deploy --only functions
```

(`firebase deploy` seul fait tout d'un coup ; le faire en 4 temps permet de voir quelle étape échoue.)

À savoir :
- Les **index** Firestore mettent quelques minutes à se construire : suivez-les dans *Firestore → Index*. Tant qu'ils ne sont pas « Activés », certaines requêtes d'app échouent.
- Le **premier déploiement des fonctions** est long (5 à 10 min) et peut demander d'activer des API : acceptez (`y`).
- Les fonctions sont déployées en région **`europe-west1`** (c'est écrit dans le code : rien à régler).
- Un avertissement sur la version de `firebase-functions` ou de Node n'est pas bloquant.

## 7. Charger les tarifs, la config et les repères (seed)

Le serveur refuse de calculer un prix tant que les tarifs n'existent pas. Le seed les crée à partir de `backend/seed/*.json`.
**Relisez les tarifs avec le client avant** (`backend/seed/pricing.json`).

Le seed doit s'identifier auprès de Google. Deux façons (choisissez-en **une**) :

**A. Avec votre compte (le plus simple)** — installez la CLI Google Cloud (https://cloud.google.com/sdk), puis :
```
gcloud auth application-default login
```

**B. Avec une clé de compte de service** — *Console Firebase → Paramètres ⚙ → Comptes de service → Générer une nouvelle clé privée*.
Enregistrez le fichier **hors du dépôt** (par exemple `C:\secrets\yando-admin.json`), puis :
```
set GOOGLE_APPLICATION_CREDENTIALS=C:\secrets\yando-admin.json       (PowerShell : $env:GOOGLE_APPLICATION_CREDENTIALS="C:\secrets\yando-admin.json")
```

Puis, **en indiquant l'identifiant de votre projet** (sinon le script vise le projet de démonstration) :

PowerShell :
```
cd backend/functions
$env:GCLOUD_PROJECT="<votre-project-id>"
npm run seed -- --prod
```
Git Bash :
```
cd backend/functions
GCLOUD_PROJECT=<votre-project-id> npm run seed -- --prod
```
Résultat attendu : `OK : 3 tarifs, config, 7 repères.`

## 8. Créer l'administrateur du tableau de bord

1. Connectez-vous une première fois avec le compte qui sera administrateur (par exemple depuis l'app passager avec son numéro de téléphone).
2. Dans la console : *Authentication → Utilisateurs* : copiez son **UID**.
3. Donnez-lui le rôle admin (même identifiant de projet qu'à l'étape 7, même identification Google) :
   ```
   cd backend/functions
   $env:GCLOUD_PROJECT="<votre-project-id>"
   npm run set-admin -- <uid>
   ```
4. Le compte doit **se reconnecter** pour que le rôle soit pris en compte.

## 9. Brancher les deux apps Android

Il y a deux apps à enregistrer dans le même projet Firebase : **passager** et **chauffeur**.

1. Console Firebase → *Paramètres du projet ⚙ → Général → Vos applications → Ajouter une application → Android*.
   - Passager : nom de package **`com.yando.yando_passager`**.
   - Chauffeur : nom de package **`com.yando.yando_chauffeur`**.
2. **Empreintes SHA** (obligatoires pour la connexion par SMS) : dans chaque app Android Firebase, *Ajouter une empreinte*.
   Pour obtenir celle de votre clé de test (debug) :
   ```
   keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android
   ```
   Copiez **SHA-1** et **SHA-256**. Pour la version publiée sur Google Play, ajoutez aussi les empreintes de la clé de publication
   (et celles de la signature Play, visibles dans la Play Console).
3. Téléchargez le fichier **`google-services.json`** de chaque app et placez-le :
   - `mobile/android/app/google-services.json` (passager)
   - `chauffeur/android/app/google-services.json` (chauffeur)

   **Ne les commitez pas** (déjà ignorés par Git : `git status` ne doit pas les montrer).
4. Ajoutez le plugin Google Services dans **chaque** app (`mobile/android/` puis `chauffeur/android/`) :
   - dans `android/settings.gradle.kts`, bloc `plugins { … }`, ajoutez :
     ```kotlin
     id("com.google.gms.google-services") version "4.4.2" apply false
     ```
   - dans `android/app/build.gradle.kts`, bloc `plugins { … }` en haut, ajoutez :
     ```kotlin
     id("com.google.gms.google-services")
     ```
   (Ne le faites qu'**après** avoir mis le `google-services.json`, sinon la compilation échoue.)
5. Lancez les apps **avec le vrai Firebase** (par défaut elles utilisent des données fictives) :
   ```
   cd mobile
   flutter run --dart-define=USE_FAKE_DATA=false
   ```
   et pour une version installable :
   ```
   flutter build apk --release --dart-define=USE_FAKE_DATA=false
   ```
   (Même chose dans `chauffeur/`.) **N'ajoutez pas `DEMO=true`** : cette option affiche des boutons de démonstration.
6. Pour que ce soit le comportement par défaut, changez la valeur par défaut de `USE_FAKE_DATA` à `false` dans
   `lib/data/data_mode.dart` de chaque app.

## 10. Le tableau de bord admin (plus tard)

`admin-dashboard/` est une application web (Vite). Elle n'est **pas** encore déclarée dans `firebase.json`.
Pour l'héberger sur Firebase :
1. `cd admin-dashboard`, `npm install`, `npm run build` (crée `dist/`).
2. Ajoutez à `firebase.json` : `"hosting": { "public": "admin-dashboard/dist" }`.
3. `firebase deploy --only hosting`.
Vérifiez avant que l'accès admin est bien protégé (rôle `admin` de l'étape 8).

## 11. Vérifier que tout marche

1. Console → *Firestore* : les collections `pricing`, `config`, `landmarks` existent.
2. Ouvrez l'app passager sur un téléphone, connectez-vous (SMS ou numéro de test), choisissez une destination : les **prix** doivent s'afficher.
3. Ouvrez l'app chauffeur avec un autre numéro, remplissez l'inscription, puis validez le dossier dans le tableau de bord (ou avec la fonction `validateDriver`).
4. Console → *Functions → Journaux* : en cas d'erreur, lisez le message (il est en français).

## Dépannage rapide

| Symptôme | Cause probable |
|---|---|
| `firebase deploy` dit que le projet est « demo » | `.firebaserc` pointe encore sur `demo-vtc-bamako` : refaites l'étape 3. |
| « Your project must be on the Blaze plan » | Passez au forfait Blaze (étape 2). |
| Le SMS n'arrive pas / « invalid app » | Empreintes SHA-1/SHA-256 manquantes (étape 9.2) ou méthode Téléphone non activée. |
| Les prix ne s'affichent pas | Seed non fait, ou fait sur le mauvais projet (étape 7 : `GCLOUD_PROJECT`). |
| Requête Firestore refusée « index required » | Index encore en construction (étape 6). |
| La compilation Android échoue sur `google-services.json` | Fichier absent ou mal placé (étape 9.3). |
