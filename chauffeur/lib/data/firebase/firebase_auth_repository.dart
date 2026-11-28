import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../repositories.dart';
import 'firebase_instances.dart';

/// Connexion par numéro de téléphone (SMS réel).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  String? _verificationId;
  int? _resendToken;
  String? _lastPhone;

  @override
  bool get isSignedIn => _auth.currentUser != null;

  @override
  Stream<bool> get signedInChanges =>
      _auth.authStateChanges().map((u) => u != null);

  @override
  String? get uid => _auth.currentUser?.uid;

  @override
  String? get phoneNumber => _auth.currentUser?.phoneNumber;

  @override
  Future<void> sendCode(String phone) {
    // Autre numéro : on repart de zéro. Même numéro : « Renvoyer le code ».
    if (phone != _lastPhone) _resendToken = null;
    _lastPhone = phone;

    final done = Completer<void>();
    _auth.verifyPhoneNumber(
      phoneNumber: '+223$phone',
      timeout: const Duration(seconds: 60),
      forceResendingToken: _resendToken,
      // Android peut lire le SMS tout seul : on connecte sans attendre la saisie.
      verificationCompleted: (credential) async {
        try {
          await _auth.signInWithCredential(credential);
        } catch (_) {
          // La saisie manuelle du code reste possible.
        }
        if (!done.isCompleted) done.complete();
      },
      verificationFailed: (e) {
        if (!done.isCompleted) done.completeError(e);
      },
      codeSent: (id, token) {
        _verificationId = id;
        _resendToken = token;
        if (!done.isCompleted) done.complete();
      },
      codeAutoRetrievalTimeout: (id) => _verificationId = id,
    );
    return done.future;
  }

  @override
  Future<void> verifyCode(String code) async {
    final id = _verificationId;
    if (id == null) throw StateError('Aucun SMS demandé.');
    try {
      await _auth.signInWithCredential(
        PhoneAuthProvider.credential(verificationId: id, smsCode: code),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-verification-code' ||
          e.code == 'session-expired') {
        throw const InvalidCodeException();
      }
      rethrow;
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await functions.httpsCallable('deleteAccount').call({'confirm': true});
    } on FirebaseFunctionsException catch (e) {
      // Course en cours, ou commission à régler : message du serveur en français.
      if (e.code == 'failed-precondition') {
        throw AccountDeletionBlocked(e.message);
      }
      rethrow;
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
