/// Connexion du chauffeur (téléphone + SMS). Contrairement à l'app passager,
/// aucun profil n'est créé ici : le dossier chauffeur est créé à l'inscription.
abstract interface class AuthRepository {
  bool get isSignedIn;
  Stream<bool> get signedInChanges;

  /// Identifiant de l'utilisateur connecté.
  String? get uid;

  /// Numéro de l'utilisateur connecté, avec l'indicatif (`+223…`).
  String? get phoneNumber;

  Future<void> sendCode(String phone);
  Future<void> verifyCode(String code);
  Future<void> signOut();

  /// Appelle la fonction serveur `deleteAccount` ({ confirm: true }).
  /// Lève [AccountDeletionBlocked] (course en cours, commission à régler).
  Future<void> deleteAccount();
}

/// Code SMS refusé par Firebase (code faux ou expiré).
class InvalidCodeException implements Exception {
  const InvalidCodeException();
}

/// Suppression impossible pour l'instant (`failed-precondition` : course en
/// cours ou commission à régler). [message] vient du serveur, en français.
class AccountDeletionBlocked implements Exception {
  const AccountDeletionBlocked([this.message]);
  final String? message;
}
