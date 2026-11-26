import 'package:flutter/material.dart';
import 'package:yando_passager/core/map/map_provider.dart';
import 'helpers/fake_map.dart';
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

  testWidgets(
    'Accueil : carte avec départ ; la destination ajoute repère et trait',
    (tester) async {
      final map = FakeMapProvider();
      await pumpApp(tester, signedIn: true, map: map);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fake-map')), findsOneWidget);
      expect(map.lastPins.length, 1);
      expect(map.lastRoute, isEmpty);

      await tester.tap(find.text("Monument de l'Indépendance"));
      await tester.pump();
      expect(map.lastPins.length, 2);
      expect(map.lastRoute.length, 2);
      expect(map.moves, isNotEmpty);
    },
  );

  testWidgets('Accueil : « recentrer » replace la carte sur Bamako', (
    tester,
  ) async {
    final map = FakeMapProvider();
    await pumpApp(tester, signedIn: true, map: map);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is Icon && w.size == 18 && w.icon == Icons.near_me_outlined,
      ),
    );
    expect(map.moves.last.lat, bamakoCenter.lat);
  });
}
