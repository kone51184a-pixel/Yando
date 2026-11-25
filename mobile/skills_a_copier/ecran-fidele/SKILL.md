---
name: ecran-fidele
description: Construire ou modifier un écran Flutter de Yando Express en reproduisant exactement la maquette du client. À utiliser pour tout écran, widget ou changement visuel.
---

# Écran fidèle à la maquette

Le design est celui du client : on ne le change pas.

1. Ouvre l'image correspondante dans `maquettes/` et lis `CLAUDE.md` (couleurs, polices, règles).
2. Liste les éléments de l'écran : textes exacts, icônes, espacements, arrondis, états (désactivé, chargement, vide, erreur).
3. Utilise uniquement le thème de `lib/core/theme/` : aucune couleur ni taille en dur dans les widgets.
4. Textes dans le fichier de textes (français), jamais en dur.
5. Branche les données via `../docs/API.md` (noms de fonctions et champs exacts). Jamais de prix calculé dans l'app.
6. Ajoute les états réseau faible : chargement, message d'erreur clair en français, bouton « Réessayer ».
7. Vérifie : `flutter analyze` sans erreur, test widget de l'écran, puis compare avec la maquette (textes, couleurs, marges).
8. Un doute sur le design = tu demandes à Ali, tu n'inventes pas. Pas de maquette = pas d'écran.
9. Les mentions « PROTOTYPE SIMULÉ », « TESTER LE RÉSEAU » et le code démo ne vont pas dans la vraie app.
10. Un commit par écran.
