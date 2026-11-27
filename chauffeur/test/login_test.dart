import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_chauffeur/core/strings.dart';
import 'package:yando_chauffeur/core/widgets/buttons.dart';

import 'helpers/pump.dart';

PrimaryButton _button(WidgetTester t) =>
    t.widget<PrimaryButton>(find.byType(PrimaryButton));

void main() {
  testWidgets(
    'Connexion chauffeur : bouton désactivé tant que le numéro est incomplet',
    (tester) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      expect(find.text(S.loginEyebrow), findsOneWidget);
      expect(find.text(S.phonePrefix), findsOneWidget);
      expect(_button(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '7012345');
      await tester.pump();
      expect(_button(tester).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '70123456');
      await tester.pump();
      expect(find.text('70 12 34 56'), findsOneWidget);
      expect(_button(tester).onPressed, isNotNull);
    },
  );

  testWidgets('Code SMS à 6 chiffres puis connexion', (tester) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '70123456');
    await tester.pump();
    await tester.tap(find.text(S.receiveCode));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(S.verifyTitle), findsOneWidget);

    await tester.enterText(find.byType(TextField), '12345');
    await tester.pump();
    expect(_button(tester).onPressed, isNull);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    expect(_button(tester).onPressed, isNotNull);

    await tester.tap(find.text(S.verifyContinue));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    // Connecté : on quitte les écrans de connexion.
    expect(find.text(S.loginEyebrow), findsNothing);
    expect(find.text(S.logout), findsOneWidget);
  });

  testWidgets('Déconnexion : retour à la connexion', (tester) async {
    await pumpApp(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.logout));
    await tester.pumpAndSettle();
    expect(find.text(S.loginEyebrow), findsOneWidget);
  });
}
