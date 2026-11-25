import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/strings.dart';

import 'helpers/pump.dart';

void main() {
  testWidgets('Accueil : textes de la maquette, sans mentions de prototype', (
    tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text(S.hello), findsOneWidget);
    expect(find.text('Mariam'), findsOneWidget);
    expect(find.text(S.newTrip), findsOneWidget);
    expect(find.text(S.whereTo), findsOneWidget);
    expect(find.text(S.departure), findsOneWidget);
    expect(find.text(S.myPosition), findsOneWidget);
    expect(find.text(S.destination), findsOneWidget);
    expect(find.text(S.chooseDestination), findsOneWidget);
    expect(find.text(S.popularDestinations), findsOneWidget);
    expect(find.text("Monument de l'Indépendance"), findsOneWidget);
    expect(find.text(S.recenter), findsOneWidget);
    expect(find.textContaining('PROTOTYPE'), findsNothing);
    expect(find.textContaining('RÉSEAU'), findsNothing);
  });

  testWidgets('Accueil : une destination populaire remplit la destination', (
    tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Monument de l'Indépendance"));
    await tester.pump();
    expect(find.text(S.chooseDestination), findsNothing);
  });
}
