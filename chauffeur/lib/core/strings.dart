/// Tous les textes de l'app chauffeur (français). Aucun texte en dur dans les widgets.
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
  static const today = "Aujourd'hui";
  static const cancel = 'Annuler';
  static const logout = 'Se déconnecter';

  // Connexion
  static const loginEyebrow = 'CONNEXION CHAUFFEUR';
  static const loginTitle = 'Bienvenue chez Yando Express';
  static const loginSubtitle =
      'Saisissez votre numéro pour recevoir un code de vérification par SMS.';
  static const phoneLabel = 'Numéro de téléphone';
  static const phonePrefix = '+223';
  static const phoneHint = '00 00 00 00';
  static const receiveCode = 'Recevoir le code';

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

  // Inscription
  static const registerEyebrow = 'INSCRIPTION CHAUFFEUR';
  static const registerTitle = 'Votre dossier';
  static const registerSubtitle =
      'Renseignez votre véhicule et ajoutez vos documents. Nous vérifions votre dossier avant de vous donner accès aux courses.';
  static const fullName = 'Nom et prénom';
  static const fullNameHint = 'Moussa Traoré';
  static const vehicleSection = 'VÉHICULE';
  static const vehicleModel = 'Modèle';
  static const vehicleModelHint = 'Jakarta 125';
  static const vehicleColor = 'Couleur';
  static const vehicleColorHint = 'Rouge';
  static const vehiclePlate = "Plaque d'immatriculation";
  static const vehiclePlateHint = 'AB-1234-MD';
  static const classSection = 'GAMME';
  static const documentsSection = 'DOCUMENTS';
  static const docLicense = 'Permis de conduire';
  static const docIdCard = "Pièce d'identité";
  static const docVehicle = 'Papiers du véhicule';
  static const docPhoto = 'Photo de profil';
  static const docRequired = 'Obligatoire';
  static const docOptional = 'Facultative';
  static const docAdded = 'Ajoutée';
  static const docTake = 'Prendre une photo';
  static const sendFile = 'Envoyer mon dossier';
  static const registerError =
      "Le dossier n'a pas pu être envoyé. Vérifiez votre connexion et réessayez.";
  static const nameMaxLength = 80;

  // Attente de validation
  static const pendingTitle = 'Dossier en cours de vérification';
  static const pendingHint =
      'Nous vérifions vos documents. Vous serez prévenu dès que votre compte sera validé.';
  static const rejectedTitle = 'Dossier refusé';
  static const rejectedHint = 'Vérifiez vos documents puis contactez-nous.';
  static const suspendedTitle = 'Compte suspendu';
  static const suspendedHint = 'Contactez-nous pour réactiver votre compte.';
  static const reasonLabel = 'Motif';

  // Accueil chauffeur
  static const hello = 'Bonjour,';
  static const offlineTitle = 'Vous êtes hors ligne';
  static const offlineHint = 'Passez en ligne pour recevoir des courses.';
  static const onlineTitle = 'Vous êtes en ligne';
  static const onlineHint = 'Vous recevez les courses proches de vous.';
  static const goOnline = 'Passer en ligne';
  static const goOffline = 'Passer hors ligne';
  // Notification permanente tant que le chauffeur est en ligne (service de premier plan)
  static const fgTitle = 'En ligne';
  static const fgText =
      'Yando Chauffeur partage votre position pour vous proposer des courses.';
  static const fgChannel = 'Chauffeur en ligne';
  static const problemPermission =
      'Autorisez la localisation de l’appareil pour passer en ligne.';
  static const problemGps =
      'Activez le GPS de votre téléphone pour passer en ligne.';
  static const newRide = 'NOUVELLE COURSE';
  static const rideProposed = 'Course proposée';
  static const accept = 'Accepter';
  static const decline = 'Refuser';
  static const secondsLeft = 'Temps pour répondre';
  static String awayKm(String km) => 'À $km km de vous';
  static const offerExpired =
      'Trop tard : cette proposition a expiré ou est partie à un autre chauffeur.';
  static const offerFailed =
      'Impossible de répondre. Vérifiez votre connexion et réessayez.';
  static const pickupLabel = 'Départ';
  static const dropoffLabel = 'Arrivée';
  // Course
  static const toPassengerTitle = 'En route vers le passager';
  static const passengerHere = 'Passager sur place';
  static const rideInProgress = 'Course en cours';
  static const iArrived = 'Je suis arrivé';
  static const startRide = 'Démarrer la course';
  static const finishRide = 'Terminer la course';
  static const cancelRide = 'Annuler la course';
  static const cancelRideTitle = 'Annuler la course ?';
  static const cancelRideHint =
      'Le passager sera prévenu et la course sera proposée à un autre chauffeur.';
  static const cancelKeep = 'Non, garder la course';
  static const cancelYes = 'Oui, annuler';
  static const askPin = 'Demandez le code PIN au passager';
  static const pinTitle = 'CODE PIN DU PASSAGER';
  static const pinWrong = 'Code incorrect. Redemandez le code au passager.';
  static const pinTooMany = 'Trop d’essais. Contactez l’assistance.';
  static const passengerLabel = 'Passager';
  static const rideActionError =
      'Action impossible pour le moment. Vérifiez votre connexion et réessayez.';
  static const rideDone = 'Course terminée';
  static const rideCancelledTitle = 'Course annulée';
  static const collectTitle = 'MONTANT À ENCAISSER';
  static const collectHint = 'À récupérer en espèces auprès du passager.';
  static const ridePrice = 'Prix de la course';
  static const pendingFeesLine = 'Frais d’annulation du passager';
  static const yourEarnings = 'Votre gain';
  static const backToHome = 'Retour à l’accueil';
  // Gains
  static const myEarnings = 'Mes gains';
  static const todayLabel = "AUJOURD'HUI";
  static String ridesCount(int n) => n > 1 ? '$n courses' : '$n course';
  static const tipsLine = 'Pourboires (comptés à part)';
  static const commissionTitle = 'COMMISSION À REVERSER';
  static const commissionHint =
      'Commission des courses payées en espèces, à reverser à Yando.';
  static const commissionNone = 'Rien à reverser pour le moment.';
  static const paymentsTitle = 'VERSEMENTS REÇUS';
  static const paymentsNone = 'Aucun versement enregistré.';
  static String balanceAfter(String amount) => 'Reste à reverser : $amount';
  // Sécurité et confidentialité / suppression du compte
  static const security = 'Sécurité et confidentialité';
  static const deleteAccount = 'Supprimer mon compte';
  static const deleteAccountIntro =
      'Votre compte et vos données personnelles seront supprimés définitivement. Cette action est irréversible.';
  static const deleteAccountConfirmTitle = 'Supprimer votre compte ?';
  static const deleteAccountConfirm = 'Supprimer définitivement';
  static const deleteBlocked =
      'Suppression impossible pour le moment : une course est en cours ou une commission reste à régler (voir Mes gains).';
  static const problemNetwork =
      'Impossible de passer en ligne. Vérifiez votre connexion et réessayez.';
}
