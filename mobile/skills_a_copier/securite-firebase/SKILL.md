---
name: securite-firebase
description: Vérifier la sécurité de l'app Flutter/Firebase avant un commit important ou une version. À utiliser dès qu'on touche à l'authentification, aux données ou avant un build.
---

# Sécurité Flutter / Firebase (défensif)

Lecture seule par défaut : on signale, on propose la correction, on attend l'accord d'Ali avant de modifier les règles Firebase.

Vérifie :
- Aucun secret dans le code ni dans git (`google-services.json`, clés, `.env`, `.jks`). Signale seulement l'emplacement.
- L'app n'écrit jamais ce que le serveur gère (courses, paiements, statuts) : tout passe par les fonctions de `../docs/API.md`.
- `users/{uid}` : seuls `name, phone, fcmToken, language, createdAt` sont écrits.
- Pas de données personnelles (téléphone, position) dans les logs ni les messages d'erreur.
- Aucun prix, aucune commission, aucun statut décidé dans l'app.
- Le bouton « Supprimer mon compte » appelle `deleteAccount`.
- Avant une version : build en mode release, pas de mode démo, pas d'écran de test, clé API restreinte à l'app.

Rapport en français simple : gravité (haute / moyenne / basse), où (fichier:ligne), risque en une phrase, correction proposée.
