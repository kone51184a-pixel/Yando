import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_chauffeur/core/strings.dart';
import 'package:yando_chauffeur/data/fake_auth_repository.dart';
import 'package:yando_chauffeur/data/fake_driver_repository.dart';
import 'package:yando_chauffeur/data/models.dart';
import 'package:yando_chauffeur/data/providers.dart';
import 'package:yando_chauffeur/data/repositories.dart';

import 'helpers/pump.dart';

class _Blocked extends FakeAuthRepository {
  _Blocked(this.message);
  final String? message;
  @override
  Future<void> deleteAccount() async => throw AccountDeletionBlocked(message);
}

Future<void> _openAccount(WidgetTester tester, FakeAuthRepository auth) async {
  final driver = FakeDriverRepository();
  await pumpApp(
    tester,
    signedIn: true,
    authRepo: auth,
    overrides: [driverRepositoryProvider.overrideWithValue(driver)],
  );
  driver.emit(
    const DriverAccount(
      status: DriverStatus.approved,
      name: 'Moussa Traoré',
      vehicleClass: VehicleClass.standard,
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.tap(find.text(S.security));
  await tester.pumpAndSettle();
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(find.byType(OutlinedButton));
  await tester.pumpAndSettle();
  await tester.tap(find.text(S.deleteAccountConfirm));
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

void main() {
  testWidgets('Supprimer le compte : confirmation, appel, déconnexion', (
    tester,
  ) async {
    await _openAccount(tester, FakeAuthRepository());
    expect(find.text(S.deleteAccountIntro), findsOneWidget);
    await _confirm(tester);
    await tester.pumpAndSettle();
    // Compte supprimé : retour à la connexion.
    expect(find.text(S.loginEyebrow), findsOneWidget);
  });

  testWidgets('Course en cours / commission : message du serveur', (
    tester,
  ) async {
    await _openAccount(
      tester,
      _Blocked('Terminez votre course avant de supprimer le compte.'),
    );
    await _confirm(tester);
    expect(
      find.text('Terminez votre course avant de supprimer le compte.'),
      findsOneWidget,
    );
    expect(find.text(S.loginEyebrow), findsNothing); // reste connecté
  });

  testWidgets('Sans message du serveur : texte clair en français', (
    tester,
  ) async {
    await _openAccount(tester, _Blocked(null));
    await _confirm(tester);
    expect(find.text(S.deleteBlocked), findsOneWidget);
  });

  testWidgets('Réseau coupé : message réseau, on reste connecté', (
    tester,
  ) async {
    await _openAccount(tester, FakeAuthRepository()..failDeletion = true);
    await _confirm(tester);
    expect(find.text(S.errorNetwork), findsOneWidget);
  });

  testWidgets('« Annuler » ferme la confirmation', (tester) async {
    await _openAccount(tester, FakeAuthRepository());
    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.cancel));
    await tester.pumpAndSettle();
    expect(find.text(S.deleteAccountConfirmTitle), findsNothing);
  });
}
