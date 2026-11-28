import 'models.dart';

/// Dossier du chauffeur : inscription, statut, droits.
abstract interface class DriverRepository {
  /// `drivers/{uid}` en temps réel (`null` tant que le dossier n'existe pas).
  Stream<DriverAccount?> watchAccount();

  /// Envoie les pièces dans Storage puis crée `drivers/{uid}` (statut `pending`).
  Future<void> register(DriverRegistration registration);

  /// À appeler après la validation par l'admin : recharge les droits
  /// (`getIdToken(true)`, voir docs/API.md).
  Future<void> refreshClaims();

  /// Enregistre le token FCM dans `drivers/{uid}.fcmToken` (seul champ que les
  /// règles laissent modifier une fois le dossier validé). Sans effet tant que
  /// le dossier n'existe pas.
  Future<void> saveFcmToken(String token);
}

/// Choix d'une photo (appareil photo ou galerie).
abstract interface class PhotoPicker {
  /// `null` si le chauffeur annule.
  Future<PickedPhoto?> pick();
}
