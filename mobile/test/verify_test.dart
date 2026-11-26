import 'package:yando_passager/data/fake_repositories.dart';
import 'package:yando_passager/data/repositories.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/core/widgets/buttons.dart';

import 'helpers/pump.dart';

PrimaryButton _button(WidgetTester t) =>
    t.widget<PrimaryButton>(find.byType(PrimaryButton));

Future<void> _openVerify(
  WidgetTester tester, [
  FakeAuthRepository? auth,
]) async {
  await pumpApp(tester, authRepo: auth);
  await tester.pumpAndSettle();
  await tester.tap(find.text(S.login));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), '70123456');
  await tester.pump();
  await tester.tap(find.text(S.receiveCode));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Vérification : textes, sans code démo, bouton désactivé', (
    tester,
  ) async {
    await _openVerify(tester);
    expect(find.text(S.verifyTitle), findsOneWidget);
    expect(find.text(S.verifySubtitle), findsOneWidget);
    expect(find.text(S.noSms), findsOneWidget);
    expect(find.text(S.resendCode), findsOneWidget);
    expect(find.text(S.getHelp), findsOneWidget);
    expect(find.textContaining('4827'), findsNothing);
    expect(find.textContaining('démo'), findsNothing);
    expect(_button(tester).onPressed, isNull);
  });

  testWidgets('Vérification : 4 chiffres activent le bouton et connectent', (
    tester,
  ) async {
    await _openVerify(tester);
    await tester.enterText(find.byType(TextField), '12345');
    await tester.pump();
    expect(_button(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    expect(_button(tester).onPressed, isNotNull);

    await tester.tap(find.text(S.verifyContinue));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    // Connecté : on arrive sur l'accueil (barre d'onglets visible).
    expect(find.text(S.tabHome), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('Vérification : « Renvoyer le code » confirme', (tester) async {
    await _openVerify(tester);
    await tester.tap(find.text(S.resendCode));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text(S.codeResent), findsOneWidget);
  });

  testWidgets('Vérification : mauvais code -> message dédié', (tester) async {
    await _openVerify(tester, _WrongCodeAuth());
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.tap(find.text(S.verifyContinue));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(S.codeWrong), findsOneWidget);
    expect(find.text(S.errorNetwork), findsNothing);
  });

  testWidgets('Vérification : 6 cases pour le code', (tester) async {
    await _openVerify(tester);
    await tester.enterText(find.byType(TextField), '12');
    await tester.pump();
    // 2 chiffres saisis + 4 points restants.
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is Container && w.constraints?.maxWidth == 8,
      ),
      findsNWidgets(4),
    );
  });
}

class _WrongCodeAuth extends FakeAuthRepository {
  @override
  Future<void> verifyCode(String code) async =>
      throw const InvalidCodeException();
}
