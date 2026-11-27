import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../models.dart' show defaultPassengerName;
import '../repositories.dart';
import 'firebase_instances.dart';

/// Connexion par numéro de téléphone (SMS réel) + création de `users/{uid}`.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  String? _verificationId;
  int? _resendToken;
  String? _lastPhone;

  @override
  bool get isSignedIn => _auth.currentUser != null;

  @override
  Stream<bool> get signedInChanges =>
      _auth.authStateChanges().map((u) => u != null);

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
          await _signIn(credential);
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
      await _signIn(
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

  Future<void> _signIn(AuthCredential credential) async {
    final result = await _auth.signInWithCredential(credential);
    final user = result.user;
    if (user != null) await _ensureProfile(user);
  }

  /// Crée `users/{uid}` à la première connexion (seuls champs autorisés :
  /// name, phone, fcmToken, language, createdAt), sinon met à jour le token.
  Future<void> _ensureProfile(User user) async {
    final ref = _db.doc('users/${user.uid}');
    final token = await _fcmToken();
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        // Le nom est demandé juste après (écran « Votre nom »).
        'name': defaultPassengerName,
        'phone': user.phoneNumber,
        'fcmToken': token,
        'language': 'fr',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else if (token != null && snap.data()?['fcmToken'] != token) {
      await ref.update({'fcmToken': token});
    }
  }

  Future<String?> _fcmToken() async {
    try {
      // TODO: à vérifier sur appareil réel (token reçu, notifications livrées).
      // getToken est déprécié, mais le backend envoie vers un token FCM classique
      // (register()/onRegistered donnent un identifiant d'installation, pas un token).
      // ignore: deprecated_member_use
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null; // Les notifications ne doivent jamais bloquer la connexion.
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await functions.httpsCallable('deleteAccount').call({'confirm': true});
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'failed-precondition') {
        throw const AccountDeletionBlocked();
      }
      rethrow;
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
