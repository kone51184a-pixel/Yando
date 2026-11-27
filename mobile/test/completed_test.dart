import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/format.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/core/widgets/buttons.dart';
import 'package:yando_passager/data/ride_models.dart';

import 'helpers/flow.dart';
import 'helpers/scripted_order.dart';

const _driver = DriverInfo(name: 'Moussa Traoré', rating: 4.8);

PrimaryButton _send(WidgetTester t) =>
    t.widget<PrimaryButton>(find.byType(PrimaryButton));

void main() {
  testWidgets('Fin de course : montant en espèces et 5 étoiles', (
    tester,
  ) async {
    final order = ScriptedOrder();
    await openRide(
      tester,
      order,
      ScriptedOrder.ride(RideState.completed, driver: _driver, feesDue: 500),
    );
    expect(find.text(S.completedTitle), findsOneWidget);
    expect(find.text(S.payDriver), findsOneWidget);
    expect(find.text(formatFcfa(2050)), findsOneWidget);
    expect(find.text(S.pendingFeesShort), findsOneWidget);
    expect(find.text(formatFcfa(500)), findsOneWidget);
    expect(find.text(S.rateTitle), findsOneWidget);
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(5));
    // Pas de pourboire en version 1.
    expect(find.textContaining('ourboire'), findsNothing);
    // Il faut choisir une note avant d'envoyer.
    expect(_send(tester).onPressed, isNull);
  });

  testWidgets('Noter 4 étoiles envoie la note puis retourne à l\'accueil', (
    tester,
  ) async {
    final order = ScriptedOrder();
    await openRide(
      tester,
      order,
      ScriptedOrder.ride(RideState.completed, driver: _driver),
    );
    await tester.tap(find.byTooltip(S.starsLabel(4)));
    await tester.pump();
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));
    expect(_send(tester).onPressed, isNotNull);

    await tester.tap(find.text(S.rateSend));
    await pumpFrames(tester);
    expect(order.ratedStars, 4);
    expect(find.text(S.thanksRating), findsOneWidget);
    expect(find.text(S.newTrip), findsOneWidget); // accueil
  });

  testWidgets('Échec réseau à l\'envoi : message, on reste', (tester) async {
    final order = ScriptedOrder()..failRate = true;
    await openRide(
      tester,
      order,
      ScriptedOrder.ride(RideState.completed, driver: _driver),
    );
    await tester.tap(find.byTooltip(S.starsLabel(5)));
    await tester.pump();
    await tester.tap(find.text(S.rateSend));
    await pumpFrames(tester);
    expect(find.text(S.errorNetwork), findsOneWidget);
    expect(find.text(S.completedTitle), findsOneWidget);
  });

  testWidgets('« Passer » retourne à l\'accueil sans noter', (tester) async {
    final order = ScriptedOrder();
    await openRide(
      tester,
      order,
      ScriptedOrder.ride(RideState.completed, driver: _driver),
    );
    await tester.tap(find.text(S.skip));
    await pumpFrames(tester);
    expect(order.ratedStars, isNull);
    expect(find.text(S.newTrip), findsOneWidget);
  });

  testWidgets('Course déjà notée : plus d\'étoiles', (tester) async {
    final order = ScriptedOrder();
    await openRide(
      tester,
      order,
      ScriptedOrder.ride(RideState.completed, driver: _driver, rated: true),
    );
    expect(find.text(S.rateTitle), findsNothing);
    expect(find.byIcon(Icons.star_outline_rounded), findsNothing);
    expect(find.text(S.backHome), findsOneWidget);
  });
}
