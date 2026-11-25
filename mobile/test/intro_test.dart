import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/strings.dart';

import 'helpers/pump.dart';

void main() {
  testWidgets('Intro : textes de la maquette, sans mentions de prototype', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    expect(find.text('Votre ville,\nplus proche.'), findsOneWidget);
    expect(find.text(S.introEyebrow), findsOneWidget);
    for (final c in S.introChips) {
      expect(find.text(c), findsOneWidget);
    }
    expect(find.text(S.login), findsOneWidget);
    expect(find.text(S.accessDemo), findsOneWidget);
    expect(find.textContaining('PROTOTYPE'), findsNothing);
    expect(find.textContaining('Aucune réservation'), findsNothing);
  });
}
