import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/core/widgets/buttons.dart';

import 'helpers/pump.dart';

PrimaryButton _button(WidgetTester t) =>
    t.widget<PrimaryButton>(find.byType(PrimaryButton));

void main() {
  testWidgets('Connexion : bouton désactivé tant que le numéro est incomplet', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.login));
    await tester.pumpAndSettle();

    expect(find.text(S.loginTitle), findsOneWidget);
    expect(find.text(S.phonePrefix), findsOneWidget);
    expect(find.text(S.phoneHint), findsOneWidget);
    expect(find.text(S.continueDemo), findsOneWidget);
    expect(find.textContaining('Aucun SMS réel'), findsNothing);
    expect(_button(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '7012345');
    await tester.pump();
    expect(_button(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '70123456');
    await tester.pump();
    expect(find.text('70 12 34 56'), findsOneWidget);
    expect(_button(tester).onPressed, isNotNull);
  });
}
