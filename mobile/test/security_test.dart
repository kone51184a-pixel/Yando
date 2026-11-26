import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/data/fake_repositories.dart';
import 'package:yando_passager/data/repositories.dart';

import 'helpers/pump.dart';

class _BlockedAuth extends FakeAuthRepository {
  @override
  Future<void> deleteAccount() async => throw const AccountDeletionBlocked();
}

Future<void> _openSecurity(WidgetTester tester, FakeAuthRepository auth) async {
  await pumpApp(tester, signedIn: true, authRepo: auth);
  await tester.pump(const Duration(seconds: 1));
  await tester.tap(find.text(S.tabProfile));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(S.security));
  await tester.tap(find.text(S.security));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Suppression : confirmation puis déconnexion', (tester) async {
    await _openSecurity(tester, FakeAuthRepository());
    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();
    expect(find.text(S.deleteAccountConfirmTitle), findsOneWidget);

    await tester.tap(find.text(S.deleteAccountConfirm));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    // Déconnecté : retour à l'intro.
    expect(find.text(S.login), findsOneWidget);
  });

  testWidgets(
    'Suppression : course en cours -> message clair, reste connecté',
    (tester) async {
      await _openSecurity(tester, _BlockedAuth());
      await tester.tap(find.byType(OutlinedButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.deleteAccountConfirm));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text(S.deleteBlockedActiveRide), findsOneWidget);
      expect(find.text(S.login), findsNothing);
    },
  );

  testWidgets('Suppression : « Annuler » ferme la confirmation', (
    tester,
  ) async {
    await _openSecurity(tester, FakeAuthRepository());
    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.cancel));
    await tester.pumpAndSettle();
    expect(find.text(S.deleteAccountConfirmTitle), findsNothing);
  });
}
