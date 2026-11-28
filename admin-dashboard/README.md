# Yando Express — tableau de bord admin

Site web (React + Vite) pour l'administration : valider les chauffeurs, débloquer les courses, suivre les commissions, régler les tarifs.

## Lancer en local avec les émulateurs
1. Terminal 1, dans `backend/functions` : `npm run serve` (émulateurs Firebase).
2. Créer un compte admin : dans l'interface des émulateurs (http://127.0.0.1:4000, onglet Authentication), ajouter un utilisateur e-mail + mot de passe, noter son uid, puis dans `backend/functions` :
   `set FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099` puis `npm run set-admin -- <uid>`
3. Terminal 2, dans `admin-dashboard` : `npm install`, copier `.env.example` en `.env`, mettre `VITE_USE_EMULATOR=true`, puis `npm run dev`.
4. Ouvrir l'adresse affichée (http://localhost:5173) et se connecter.

## Avec le vrai projet Firebase
Remplir `.env` avec les valeurs de la console Firebase (application Web), `VITE_USE_EMULATOR=false`, `npm run build`, puis héberger le dossier `dist/` (Firebase Hosting ou Cloudflare Pages).
Seuls les comptes qui ont le droit `admin` (npm run set-admin) peuvent entrer : les règles de sécurité refusent tout le reste.

## Pages
- **Chauffeurs** : dossiers à valider (documents consultables), demandes de changement de profil, suspension / réactivation.
- **Courses** : courses actives (terminer ou annuler une course bloquée), courses signalées à vérifier, historique.
- **Argent** : commissions dues par les chauffeurs (enregistrer un versement), paiements Mobile Money à confirmer à la main.
- **Réglages** : commission, frais d'annulation, rayon de recherche, Mobile Money on/off, tarifs des 3 gammes.
