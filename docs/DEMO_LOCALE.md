# Démo en réseau local (2 téléphones + émulateurs Firebase sur le PC)

But : montrer l'application **passager** sur un téléphone et l'application **chauffeur** sur un autre, sans projet Firebase
en ligne. Les deux téléphones parlent aux **émulateurs Firebase** qui tournent sur le PC, via le Wi-Fi.
Rien n'est envoyé sur Internet (sauf le calcul d'itinéraire OSRM et les tuiles de la carte, voir « Limites »).

> Les données vivent dans la mémoire des émulateurs : **tout est perdu quand on les arrête** (il faut refaire le seed).
> Les SMS ne sont pas réels : le code à 6 chiffres se lit sur le PC (étape 5).

## En 10 lignes (la démo, de A à Z)
1. **PC** : `ipconfig` → notez l'IPv4 de la carte **Wi-Fi** (pas VirtualBox/VMware). Ici : `192.168.1.36`.
2. **Pare-feu** (PowerShell en administrateur) : `New-NetFirewallRule -DisplayName "Yando démo émulateurs" -Direction Inbound -Protocol TCP -LocalPort 9099,5001,8085,9000,9199 -Action Allow -Profile Private`
3. **Émulateurs** (racine du dépôt) : `firebase emulators:start --config firebase.demo.json --project demo-vtc-bamako --only auth,functions,firestore,database,storage` — attendre `All emulators ready!`, laisser la fenêtre ouverte.
4. **2ᵉ fenêtre** : `node demo-locale/outils.js seed` puis `node demo-locale/outils.js chauffe` (≈ 1 min, évite les échecs au premier appel).
5. **Installer** : copier `Demo-passager.apk` et `Demo-chauffeur.apk` sur chaque téléphone (ou `adb install -r …`), accepter « sources inconnues », puis autoriser la **localisation** à l'ouverture. Les téléphones doivent être sur le **même Wi-Fi** que le PC.
6. **Chauffeur** : « Se connecter » → numéro (ex. `70 00 00 01`) → « Recevoir le code » ; sur le PC `node demo-locale/outils.js codes` affiche le code à 6 chiffres → le saisir → remplir l'inscription (nom, véhicule, 3 photos).
7. **Valider le chauffeur** (PC) : `node demo-locale/outils.js validate` → le téléphone passe seul à l'accueil → **« Passer en ligne »**.
8. **Passager** : « Se connecter » → autre numéro (ex. `70 00 00 02`) → `node demo-locale/outils.js codes` → code → saisir son nom.
9. **Course** : passager = destination → gamme → « Commander » ; chauffeur = « Accepter » (15 s) → « Je suis arrivé » → saisir le **code PIN affiché sur le téléphone passager** → « Terminer » (montant à encaisser) ; le passager note la course.
10. **Tout arrêter** : Ctrl+C dans la fenêtre des émulateurs (sinon `cd backend/functions && npm run emulators:stop`), puis `Remove-NetFirewallRule -DisplayName "Yando démo émulateurs"`. Les données disparaissent.

Les APK `Demo-*.apk` contiennent l'adresse du PC : si elle change, il faut **recompiler** (étape 4 plus bas).

## 0. Ce qu'il faut
- Le PC et les 2 téléphones Android **sur le même Wi-Fi** (ou le PC en point d'accès, ou les téléphones sur le point d'accès du PC).
  Certains Wi-Fi (invités, écoles, hôtels) isolent les appareils entre eux : la démo ne marchera pas dessus.
- Sur le PC : Flutter, Node, Firebase CLI (`firebase --version`), Java (pour les émulateurs), et le backend compilé :
  ```
  cd backend/functions
  npm install
  npm run build
  ```
- Un fichier `backend/functions/.env` (voir `DEPLOIEMENT.md`, étape 5).
- Les téléphones : mode développeur + débogage USB (ou copier l'APK à la main).

## 1. Trouver l'adresse IP du PC
```
ipconfig
```
Cherchez la section **« Carte réseau sans fil Wi-Fi »** (ou Ethernet) et notez son **adresse IPv4**, par exemple `192.168.1.36`.
Ignorez les cartes `VirtualBox`, `VMware`, `vEthernet` (WSL/Hyper-V) : les téléphones ne les voient pas.
Cette adresse **peut changer** quand le PC se reconnecte au Wi-Fi : revérifiez-la avant chaque démo et recompilez les apps si elle a changé.

## 2. Ouvrir le pare-feu Windows (réseau privé seulement)
Ports à autoriser en **entrée (TCP)** :

| Port | Service |
|---|---|
| 9099 | Authentification (connexion par téléphone) |
| 5001 | Fonctions (prix, commande, offres…) |
| 8085 | Firestore |
| 9000 | Base temps réel (position des chauffeurs) |
| 9199 | Storage (photos des documents du chauffeur) |

PowerShell **en administrateur** :
```
New-NetFirewallRule -DisplayName "Yando démo émulateurs" -Direction Inbound -Protocol TCP -LocalPort 9099,5001,8085,9000,9199 -Action Allow -Profile Private
```
Si Windows affiche une fenêtre « Autoriser java / node sur les réseaux ? », cochez **réseaux privés** seulement.
Le réseau Wi-Fi doit être de type **Privé** (Paramètres → Réseau et Internet → Wi-Fi → propriétés du réseau).

**Après la démo**, supprimez la règle :
```
Remove-NetFirewallRule -DisplayName "Yando démo émulateurs"
```
Les émulateurs n'ont **aucune sécurité réelle** (tout le monde sur le Wi-Fi peut s'y connecter) : n'utilisez que un réseau de confiance.

## 3. Démarrer les émulateurs (à l'écoute de tout le réseau)
À la **racine du dépôt**. Le fichier `firebase.demo.json` met les émulateurs sur `0.0.0.0` (le `firebase.json` normal reste sur `localhost`).
```
node backend/functions/scripts/free-ports.js
firebase emulators:start --config firebase.demo.json --project demo-vtc-bamako --only auth,functions,firestore,database,storage
```
Attendez `All emulators ready!`. Laissez cette fenêtre ouverte. L'interface de suivi est sur le PC : http://127.0.0.1:4000.

Dans **une 2ᵉ fenêtre**, chargez les tarifs, la config et les repères (à refaire à chaque démarrage) :
```
node demo-locale/outils.js seed
```
Résultat attendu : `OK : 3 tarifs, config, 7 repères.`

Puis **chargez les fonctions** (≈ 1 min) : les émulateurs ne les chargent qu'au premier appel, ce qui prend 5 à 20 s et peut
échouer (« Connexion trop faible » dans l'app) sur un PC chargé. Faites-le **avant** de donner les téléphones :
```
node demo-locale/outils.js chauffe
```
Résultat attendu : `Fonctions chargées : la démo peut commencer.`

*(Test rapide : sur un téléphone, ouvrez `http://192.168.1.36:9099` dans le navigateur — remplacez par l'IP du PC. « Ready » ou du texte = ça passe. Si ça ne charge pas : pare-feu, Wi-Fi isolé ou mauvaise IP.)*

## 4. Compiler les 2 apps (build debug, IP du PC en paramètre)
Remplacez `192.168.1.36` par l'adresse de l'étape 1.

Passager :
```
cd mobile
flutter build apk --debug --dart-define=USE_FAKE_DATA=false --dart-define=USE_FIREBASE_EMULATOR=true --dart-define=EMULATOR_HOST=192.168.1.36
```
Chauffeur :
```
cd chauffeur
flutter build apk --debug --dart-define=USE_FAKE_DATA=false --dart-define=USE_FIREBASE_EMULATOR=true --dart-define=EMULATOR_HOST=192.168.1.36
```
Les APK sont dans `mobile/build/app/outputs/flutter-apk/app-debug.apk` et `chauffeur/build/app/outputs/flutter-apk/app-debug.apk`.
Installation (téléphone branché en USB) : `adb install -r <chemin>\app-debug.apk` — ou copiez le fichier sur le téléphone.
**Ne commitez jamais ces APK.**

Sans le paramètre `EMULATOR_HOST`, les apps visent `10.0.2.2` (l'émulateur Android du PC) : c'est le mode des essais habituels.
Un build **debug** est obligatoire : seul lui autorise la connexion non chiffrée (`http`) vers les émulateurs.

## 5. Dérouler la démo
Au premier lancement, accordez la **localisation** (et les notifications) aux deux apps. Le GPS des téléphones doit être activé.

1. **Chauffeur** : « Se connecter » → numéro (ex. `70 00 00 01`) → « Recevoir le code ».
   Sur le PC : `node demo-locale/outils.js codes` affiche le code à 6 chiffres → saisissez-le dans l'app.
   Remplissez l'inscription (nom, véhicule, gamme, 3 photos de documents) → « Dossier en cours de vérification ».
2. **Admin** (sur le PC) : `node demo-locale/outils.js validate` valide le dernier dossier en attente. Le téléphone passe tout seul à l'accueil.
3. **Chauffeur** : « Passer en ligne » (la notification « En ligne » apparaît).
4. **Passager** : « Se connecter » → autre numéro (ex. `70 00 00 02`) → `outils.js codes` → code → « Votre nom ».
   Accueil → toucher une destination → choisir la gamme → « Commander ».
5. **Chauffeur** : l'offre s'affiche avec le compte à rebours de 15 s → « Accepter » → « Je suis arrivé ».
6. **Passager** : voit le chauffeur approcher, puis le **code PIN** ; **Chauffeur** : saisit le PIN → course en cours → « Terminer ».
7. Le chauffeur voit le **montant à encaisser** et ses gains ; le passager note la course.

Sans second téléphone, `node demo-locale/outils.js order` fait commander un faux passager (Grand Marché → ACI 2000).

## 6. Arrêter
Ctrl+C dans la fenêtre des émulateurs (sinon `cd backend/functions && npm run emulators:stop`), puis supprimez la règle de pare-feu (étape 2).

## Limites à connaître
- **Non testé sur de vrais téléphones à ce jour** : le mode a été vérifié avec l'émulateur Android du PC qui se connecte à l'adresse Wi-Fi du PC (connexion par code, profil, accueil). Premier essai à faire avant la démo officielle.
- **Position GPS** : la carte est limitée à Bamako. Hors de Bamako elle reste grise ; pour une démo ailleurs, simulez une position à Bamako sur les téléphones, ou restez près du PC si vous êtes à Bamako.
  Le chauffeur n'est proposé que s'il est proche du départ du passager : gardez les deux téléphones proches.
- **Internet requis sur le PC** (calcul d'itinéraire OSRM) **et sur les téléphones** (fond de carte OpenStreetMap). Le Wi-Fi sans Internet ne suffit pas.
- **Pas de notifications push** : FCM n'existe pas dans les émulateurs. Le chauffeur reçoit quand même les offres (lues dans Firestore) tant que l'app est ouverte, ou en ligne avec la notification permanente.
- **Pas de vrais SMS** : le code se lit avec `outils.js codes` ou dans l'interface http://127.0.0.1:4000/auth.
- Les photos de documents du chauffeur utilisent l'appareil photo réel du téléphone (le mode de photos factices n'est pas activé).
- Les données disparaissent à l'arrêt des émulateurs.
