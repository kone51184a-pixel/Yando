import 'dart:async';

import 'repositories.dart';

class FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<bool>.broadcast();
  bool _signedIn = false;

  @override
  bool get isSignedIn => _signedIn;

  @override
  Stream<bool> get signedInChanges => _controller.stream;

  @override
  String? get uid => _signedIn ? 'fake-driver' : null;

  @override
  String? get phoneNumber => _signedIn ? '+22370000000' : null;

  @override
  Future<void> sendCode(String phone) async =>
      Future<void>.delayed(const Duration(milliseconds: 400));

  @override
  Future<void> verifyCode(String code) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _signedIn = true;
    _controller.add(true);
  }

  bool blockDeletion = false;
  bool failDeletion = false;

  @override
  Future<void> deleteAccount() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (blockDeletion) throw const AccountDeletionBlocked();
    if (failDeletion) throw Exception('réseau');
  }

  @override
  Future<void> signOut() async {
    _signedIn = false;
    _controller.add(false);
  }
}
