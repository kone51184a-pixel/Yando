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
}
