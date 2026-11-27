import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/format.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/data/providers.dart';
import 'package:yando_passager/data/ride_models.dart';

import 'helpers/pump.dart';
import 'helpers/scripted_order.dart';

/// Home -> destination populaire -> « Commander » : on arrive sur la course.
Future<void> _orderRide(WidgetTester tester, ScriptedOrder order) async {
  await pumpApp(
    tester,
    signedIn: true,
    overrides: [orderRepositoryProvider.overrideWithValue(order)],
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tester.tap(find.text("Monument de l'Indépendance"));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tester.tap(find.text(S.order));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  testWidgets('Recherche : compte à rebours, résumé et annulation', (
    tester,
  ) async {
    final order = ScriptedOrder();
    await _orderRide(tester, order);

    expect(order.lastRideId, 'r1');
    expect(find.text(S.searchingTitle), findsOneWidget);
    expect(find.text(S.timeLeft), findsOneWidget);
    expect(find.text("Monument de l'Indépendance"), findsOneWidget);
    expect(find.text(formatFcfa(2050)), findsOneWidget);
    expect(find.text(S.cancelRide), findsOneWidget);

    // Minuteur au format mm:ss (≈ 01:15 au départ).
    expect(find.textContaining(RegExp(r'^\d\d:\d\d$')), findsOneWidget);
  });

  testWidgets('Recherche : annuler la course affiche « Course annulée »', (
    tester,
  ) async {
    final order = ScriptedOrder();
    await _orderRide(tester, order);
    await tester.tap(find.text(S.cancelRide));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(order.cancelCalls, 1);
    expect(find.text(S.cancelledTitle), findsOneWidget);
    await tester.tap(find.text(S.backHome));
    await tester.pumpAndSettle();
    expect(find.text(S.newTrip), findsOneWidget); // accueil
  });

  testWidgets('Recherche : échec réseau à l\'annulation -> message, on reste', (
    tester,
  ) async {
    final order = ScriptedOrder(failCancel: true);
    await _orderRide(tester, order);
    await tester.tap(find.text(S.cancelRide));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.text(S.errorNetwork), findsOneWidget);
    expect(find.text(S.searchingTitle), findsOneWidget);
  });

  testWidgets('Recherche : délai dépassé -> « Encore quelques instants… »', (
    tester,
  ) async {
    final order = ScriptedOrder();
    await _orderRide(tester, order);
    order.emit(
      ScriptedOrder.ride(
        RideState.searching,
        createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(S.searchExtended), findsOneWidget);
  });

  testWidgets('Aucun chauffeur : message et « Recommander »', (tester) async {
    final order = ScriptedOrder();
    await _orderRide(tester, order);
    order.emit(ScriptedOrder.ride(RideState.noDriver));
    await tester.pump();
    await tester.pump();

    expect(find.text(S.noDriverTitle), findsOneWidget);
    expect(find.text(S.noDriverHint), findsOneWidget);
    await tester.tap(find.text(S.reorder));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    // Retour à la commande, même destination.
    expect(find.text(S.order), findsOneWidget);
    expect(find.text("Monument de l'Indépendance"), findsOneWidget);
  });

  testWidgets('Course introuvable : message et retour à l\'accueil', (
    tester,
  ) async {
    final order = ScriptedOrder();
    await _orderRide(tester, order);
    order.emit(null);
    await tester.pump();
    await tester.pump();
    expect(find.text(S.rideNotFound), findsOneWidget);
  });
}
