import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/map/map_provider.dart';
import 'package:yando_passager/core/strings.dart';

import 'helpers/fake_map.dart';
import 'helpers/pump.dart';

Future<void> _openHome(WidgetTester tester, {FakeMapProvider? map}) async {
  await pumpApp(tester, signedIn: true, map: map);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Accueil : textes de la maquette, sans mentions de prototype', (
    tester,
  ) async {
    await _openHome(tester);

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

  testWidgets('Accueil : une destination populaire ouvre la commande', (
    tester,
  ) async {
    await _openHome(tester);
    await tester.tap(find.text("Monument de l'Indépendance"));
    await tester.pumpAndSettle();
    // Écran de commande, destination déjà choisie.
    expect(find.text(S.destination), findsOneWidget);
    expect(find.text("Monument de l'Indépendance"), findsOneWidget);
    expect(find.text(S.order), findsOneWidget);
  });

  testWidgets('Accueil : le champ Destination ouvre la commande', (
    tester,
  ) async {
    await _openHome(tester);
    await tester.tap(find.text(S.chooseDestination));
    await tester.pumpAndSettle();
    expect(find.text(S.searchPlace), findsOneWidget);
  });

  testWidgets('Accueil : la carte montre le départ', (tester) async {
    final map = FakeMapProvider();
    await _openHome(tester, map: map);
    expect(find.byKey(const Key('fake-map')), findsOneWidget);
    expect(map.lastPins.length, 1);
    expect(map.lastRoute, isEmpty);
  });

  testWidgets('Accueil : « recentrer » replace la carte sur Bamako', (
    tester,
  ) async {
    final map = FakeMapProvider();
    await _openHome(tester, map: map);
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is Icon && w.size == 18 && w.icon == Icons.near_me_outlined,
      ),
    );
    expect(map.moves.last.lat, bamakoCenter.lat);
  });

  testWidgets('Accueil : l\'icône de profil ouvre l\'onglet Profil', (
    tester,
  ) async {
    await _openHome(tester);
    await tester.tap(find.byIcon(Icons.person_outline).first);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(S.myProfile), findsOneWidget);
    expect(find.text(S.information), findsOneWidget);
    await tester.pump(
      const Duration(seconds: 1),
    ); // laisse finir les données fictives
  });
}
