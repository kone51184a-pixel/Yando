/// Tous les textes de l'app (français). Prévu pour une traduction plus tard :
/// aucun texte en dur dans les widgets.
abstract final class S {
  // Commun
  static const appNameYando = 'YANDO';
  static const appNameExpress = 'EXPRESS';
  static const retry = 'Réessayer';
  static const loading = 'Chargement…';
  static const errorGeneric =
      'Une erreur est survenue. Vérifiez votre connexion et réessayez.';
  static const errorNetwork =
      'Connexion trop faible. Vérifiez votre réseau et réessayez.';
  static const currency = 'FCFA';

  // Intro
  static const introEyebrow = 'BAMAKO À PORTÉE DE MAIN';
  static const introTitle = 'Votre ville,\nplus proche.';
  static const introSubtitle =
      'Commandez un trajet fiable en quelques instants, partout dans Bamako.';
  static const introChips = ['Simple', 'Local', 'Sécurisé'];
  static const login = 'Se connecter';
  static const accessDemo = 'Accéder à la démo';

  // Connexion téléphone
  static const loginEyebrow = 'CONNEXION PASSAGER';
  static const loginTitle = 'Bienvenue chez Yando Express';
  static const loginSubtitle =
      'Saisissez votre numéro pour recevoir un code de vérification par SMS.';
  static const phoneLabel = 'Numéro de téléphone';
  static const phonePrefix = '+223';
  static const phoneHint = '00 00 00 00';
  static const receiveCode = 'Recevoir le code';
  static const continueDemo = 'Continuer avec le compte démo';

  // Vérification
  static const verifyTitle = 'Vérifiez votre numéro';
  static const verifySubtitle = 'Saisissez le code à 6 chiffres reçu par SMS.';
  static const noSms = "Vous n'avez pas reçu le SMS ?";
  static const resendCode = 'Renvoyer le code';
  static const getHelp = "Obtenir de l'aide";
  static const verifyContinue = 'Vérifier et continuer';
  static const codeResent = 'Code renvoyé par SMS.';
  static const helpSoon = "L'aide arrive bientôt.";
  static const codeWrong = 'Code incorrect. Réessayez.';

  // Onglets
  static const tabHome = 'Accueil';
  static const tabRides = 'Courses';
  static const tabProfile = 'Profil';

  // Accueil
  static const hello = 'Bonjour,';
  static const newTrip = 'NOUVEAU TRAJET';
  static const whereTo = 'Où allez-vous ?';
  static const departure = 'Départ';
  static const myPosition = 'Ma position actuelle';
  static const destination = 'Destination';
  static const chooseDestination = 'Choisir un lieu à Bamako';
  static const popularDestinations = 'DESTINATIONS POPULAIRES';
  static const recenter = 'Recentrer sur ma position';

  // Mes courses
  static const myRides = 'Mes courses';
  static const thisMonth = 'CE MOIS-CI';
  static const history = 'Historique';
  static const statusCompleted = 'Terminée';
  static const statusCancelled = 'Annulée';
  static const noRides = "Vous n'avez pas encore de course.";
  static String ridesCount(int n) => n > 1 ? '$n courses' : '$n course';

  // Détail
  static const rideDetail = 'DÉTAIL DE LA COURSE';
  static const category = 'Catégorie';
  static const to = 'vers';
  static const amount = 'Montant';
  static const viewReceipt = 'Consulter le reçu';
  static const today = "Aujourd'hui";

  // Profil
  static const myProfile = 'Mon profil';
  static const edit = 'Modifier';
  static const editNameTitle = 'Modifier mon nom';
  static const nameLabel = 'Nom';
  static const nameHint = 'Votre nom';
  static const save = 'Enregistrer';
  static const nameRequired = 'Saisissez votre nom.';
  static const nameMaxLength = 80;
  static const information = 'INFORMATIONS';
  static const phone = 'Téléphone';
  static const language = 'Langue';
  static const languageFrench = 'Français';
  static const settings = 'PARAMÈTRES';
  static const notifications = 'Notifications';
  static const notificationsHint = 'Recevoir les alertes de vos courses';
  static const security = 'Sécurité et confidentialité';
  static const logout = 'Se déconnecter';

  // Sécurité et confidentialité / suppression du compte
  static const deleteAccount = 'Supprimer mon compte';
  static const deleteAccountIntro =
      'Votre compte et vos données personnelles seront supprimés définitivement. Cette action est irréversible.';
  static const deleteAccountConfirmTitle = 'Supprimer votre compte ?';
  static const deleteAccountConfirm = 'Supprimer définitivement';
  static const cancel = 'Annuler';
  static const deleteBlockedActiveRide =
      'Vous avez une course en cours. Terminez-la ou annulez-la avant de supprimer votre compte.';

  // Commande (écran sans maquette : voir docs/ECRANS_A_VALIDER.md)
  static const searchPlace = 'Rechercher un lieu';
  static const noPlaceFound = 'Aucun lieu trouvé.';
  static const placesTitle = 'LIEUX À BAMAKO';
  static const changeDestination = 'Changer';
  static const estimating = 'Calcul du prix…';
  static const chooseRide = 'CHOISIR UNE GAMME';
  static const payment = 'PAIEMENT';
  static const cash = 'Espèces';
  static const cashHint = 'À payer au chauffeur à la fin de la course';
  static const order = 'Commander';
  static const pendingFeesTitle = "Frais d'annulation en attente";
  static const pendingFeesHint =
      'Ils seront ajoutés à cette course (course précédente annulée).';
  static const orderOutOfRange =
      'Ce lieu est en dehors de la zone de Bamako desservie.';
  static const orderTooMany =
      'Trop de commandes en peu de temps. Réessayez dans quelques minutes.';
  static const orderActiveRide = 'Vous avez déjà une course en cours.';
  static const locating = 'Localisation en cours…';
  static const positionDenied =
      'Nous avons besoin de votre position pour que le chauffeur vous retrouve. Autorisez la localisation.';
  static const positionDeniedForever =
      'La localisation est bloquée pour Yando Express. Autorisez-la dans les réglages du téléphone.';
  static const positionGpsOff =
      'Le GPS de votre téléphone est éteint. Activez-le pour indiquer où vous êtes.';
  static const positionUnavailable =
      'Votre position est introuvable pour le moment. Vérifiez le GPS puis réessayez.';
  static const openSettings = 'Ouvrir les réglages';
  static String distanceDuration(String km, int min) => '$km km • $min min';

  // Suivi de la course (écrans sans maquette)
  static const searchingTitle = "Recherche d'un chauffeur…";
  static const searchingHint =
      'Nous contactons les chauffeurs proches de vous.';
  static const timeLeft = 'Temps restant';
  static const searchExtended = 'Encore quelques instants…';
  static const cancelRide = 'Annuler la course';
  static const rideNotFound = 'Course introuvable.';
  static const backHome = "Retour à l'accueil";
  static const noDriverTitle = 'Aucun chauffeur disponible';
  static const noDriverHint =
      "Aucun chauffeur n'a accepté votre course. Réessayez dans un instant.";
  static const reorder = 'Recommander';
  static const cancelledTitle = 'Course annulée';
  static const cancelledHint = "Votre course a été annulée.";
  static const cancellationFeeLabel = "Frais d'annulation";
  static const ride = 'COURSE';
  static const price = 'Prix';
  static const pendingFeesShort = "Frais d'annulation en attente";
  static const rideInProgressSoon = 'Suivi de la course…';
  static const yourName = 'Votre nom';
  static const yourNameSubtitle =
      'Il sera affiché à votre chauffeur pour qu’il vous reconnaisse.';
  static const continueLabel = 'Continuer';
  static const completedTitle = 'Course terminée';
  static const payDriver = 'À payer au chauffeur, en espèces';
  static const rateTitle = 'Notez votre chauffeur';
  static const rateSend = 'Envoyer ma note';
  static const skip = 'Passer';
  static const thanksRating = 'Merci pour votre note.';
  static String starsLabel(int n) => n > 1 ? '$n étoiles' : '$n étoile';
  static const tripAssignedTitle = 'Votre chauffeur arrive';
  static const tripArrivedTitle = 'Votre chauffeur est là';
  static const tripInProgressTitle = 'Course en cours';
  static const pinTitle = 'CODE PIN';
  static const pinHint = 'Donnez ce code au chauffeur pour démarrer la course.';
  static const cancelConfirmTitle = 'Annuler la course ?';
  static const cancelWarningFree = "L'annulation est gratuite pour le moment.";
  static String cancelWarningFee(String amount) =>
      'Le délai gratuit est dépassé : $amount de frais seront ajoutés à votre prochaine course.';
  static const cancelKeep = 'Non, garder la course';
  static const cancelYes = 'Oui, annuler';
  static String cancelFeeCharged(String amount) =>
      "Frais d'annulation : $amount, à payer avec votre prochaine course.";
}
