# Yando Express — application passager (Flutter)

Instructions pour Claude Code. Lis ce fichier en entier avant d'écrire du code.

## Règle n°1 : le design du client NE CHANGE PAS
Les 7 maquettes sont dans `maquettes/` (validées par le client). Reproduis-les à l'identique :
mêmes couleurs, mêmes textes, mêmes espacements, mêmes icônes, mêmes arrondis.
Ne rien « améliorer », ne rien ajouter visuellement. Un doute → on demande à Ali, on n'invente pas.

## Ce qui est à construire
Application **passager** (Flutter, Android d'abord). L'app chauffeur est un second projet, `../chauffeur`, qui reprend
`lib/core` et la connexion (voir « Version 1 » plus bas).
Le serveur est prêt dans `../backend` (Firebase). Le contrat complet est dans `../docs/API.md` : **c'est la référence**
pour les noms de fonctions, les champs et les statuts. Ne jamais recalculer un prix dans l'app : il vient du serveur.

## Design (relevé sur les maquettes)
- Bleu marine (fond intro, cartes, titres) : `#003366`
- Orange (boutons, accents, onglet actif, logo) : `#FF6B00` ; bouton désactivé = orange très clair (~30 % d'opacité)
- Fond de page : `#F4F7F8` ; surfaces : blanc `#FFFFFF`
- Eau sur la carte : `#CCE1E6` ; tracé de l'itinéraire : orange pointillé
- Typographie : police géométrique arrondie type **Manrope** (package `google_fonts`). Titres gras, petits libellés orange en MAJUSCULES espacées (ex. « NOUVEAU TRAJET »).
- Coins très arrondis (cartes ~20–24, boutons ~14–16), ombres légères.
- Logo : carré orange arrondi avec un « Y » blanc + texte « YANDO » (bleu) « EXPRESS » (orange).
- Mettre toutes les couleurs et styles dans `lib/core/theme/` (un seul endroit).

## Écrans (dans l'ordre des maquettes)
1. **Intro** (`01`) : fond bleu, « Votre ville, plus proche. », puces Simple / Local / Sécurisé, boutons « Se connecter » et « Accéder à la démo ».
2. **Connexion téléphone** (`02`) : préfixe +223, champ « 00 00 00 00 », bouton « Recevoir le code » (désactivé tant que le numéro est incomplet), « Continuer avec le compte démo ».
3. **Vérification** (`03`) : code à **6 chiffres** (Firebase envoie 6 chiffres ; la maquette en montrait 4), « Renvoyer le code », « Obtenir de l'aide », « Vérifier et continuer ».
4. **Accueil** (`04`) : « Bonjour, <prénom> », carte avec départ/destination, « Où allez-vous ? », destinations populaires, « Recentrer sur ma position », barre d'onglets Accueil / Courses / Profil.
5. **Mes courses** (`05`) : résumé du mois (nombre de courses + total FCFA), historique avec statut (Terminée / Annulée).
6. **Détail d'une course** (`06`) : feuille du bas (catégorie, départ → arrivée, montant, « Consulter le reçu »).
7. **Profil** (`07`) : infos (téléphone, langue, historique), notifications, « Sécurité et confidentialité », « Se déconnecter ».

Les mentions « PROTOTYPE SIMULÉ », « TESTER LE RÉSEAU », « Aucun SMS réel… » et le code démo « 4827 » appartiennent à la
**maquette** : ne les mets pas dans la vraie app. Le mode démo n'existe que si on le demande plus tard.
## Version 1 (décision d'Ali) : Android seulement, espèces seulement
Objectif : une version 1 qui marche de bout en bout. Hors périmètre pour l'instant : chat, partage de trajet, reçu,
pourboire, Mobile Money.

**Écrans sans maquette** (commande, recherche du chauffeur, course en cours, fin de course, « Votre nom », et tout l'app
chauffeur) : on les crée nous-mêmes, **dans le style existant** — mêmes composants (`lib/core/widgets`), même thème
(`lib/core/theme`), **aucune nouvelle couleur**. Chacun est listé dans `../docs/ECRANS_A_VALIDER.md` avec une capture,
pour validation par le client/designer. Ne pas le présenter comme « conforme à une maquette ».

Les écrans passager sont codés dans l'ordre : commande → recherche du chauffeur → chauffeur en route / en cours →
fin de course (note 1 à 5) → « Votre nom ». Ensuite l'app chauffeur dans `../chauffeur` (second projet Flutter, mêmes
`lib/core` et connexion). Un commit + un push par écran. Le contrat des fonctions et des statuts est `../docs/API.md` ;
si le backend doit changer, le dire tout de suite à Ali.

## Branchement au serveur (voir `../docs/API.md`)
- Connexion : Firebase Auth par numéro de téléphone (SMS réel). Prévoir un **plan B** si le SMS n'arrive pas (« Obtenir de l'aide »).
- Création du profil `users/{uid}` : `name, phone, fcmToken, language, createdAt` (seuls champs autorisés).
- Accueil : `estimatePrice` ; destinations populaires = collection `landmarks`.
- Mes courses : `rides` où `passengerId == uid`, triées par `createdAt` ; détail depuis le document de la course (+ `payments/{rideId}`).
- Profil : « Se déconnecter » ; **« Supprimer mon compte »** à ajouter dans « Sécurité et confidentialité » → fonction `deleteAccount` (obligatoire Google Play). Il s'agit d'un ajout fonctionnel demandé par les stores : le placer dans l'écran existant, sans changer le style, et en informer Ali.
- Mobile Money : masqué tant que `estimatePrice.mobileMoneyEnabled` est `false`.
- Région des fonctions : `europe-west1`. Utiliser `cloud_functions`, `cloud_firestore`, `firebase_auth`, `firebase_messaging`.

## Façon de travailler
- Architecture simple : `lib/core` (thème, constantes), `lib/features/<écran>/` (ui + logique), `lib/data` (accès Firebase).
  Gestion d'état : Riverpod. Navigation : go_router.
- Tout le texte est en **français**, prévu pour une traduction plus tard (fichier de textes, pas de texte en dur dans les widgets).
- Réseau faible au Mali : états de chargement, erreurs claires en français, aucun écran bloqué sans réponse.
- Avant de dire « terminé » : `flutter analyze` sans erreur, `flutter test`, et comparer chaque écran avec sa maquette.
- Ne pas committer : `google-services.json`, clés, `.env`.
- Commits petits, un par écran.
- **Après chaque commit : `git push origin mobile-passager`.** Aucun travail ne doit exister seulement sur le disque F:.
  Si le push échoue, le dire tout de suite à Ali. Jamais de push sur `main` sans lui en parler.
