import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/format.dart';
import 'package:yando_passager/core/map/map_provider.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/data/providers.dart';
import 'package:yando_passager/data/ride_models.dart';

import 'helpers/fake_map.dart';
import 'helpers/pump.dart';
import 'helpers/scripted_order.dart';

const _driver = DriverInfo(
  name: 'Moussa Traoré',
  rating: 4.8,
  vehicleModel: 'Toyota Corolla',
  vehicleColor: 'Grise',
  plate: 'AB-1234-MD',
);

Future<void> _pumpSome(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Commande une course puis amène le suivi à l'état voulu.
Future<void> _openTrip(
  WidgetTester tester,
  ScriptedOrder order,
  LiveRide ride, {
  FakeMapProvider? map,
}) async {
  await pumpApp(
    tester,
    signedIn: true,
    map: map,
    overrides: [orderRepositoryProvider.overrideWithValue(order)],
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tester.tap(find.text("Monument de l'Indépendance"));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tester.tap(find.text(S.order));
  await _pumpSome(tester);
  order.emit(ride);
  await _pumpSome(tester);
}

void main() {
  testWidgets('Chauffeur en route : fiche, PIN, prix, annulation', (
    tester,
  ) async {
    final order = ScriptedOrder();
    await _openTrip(
      tester,
      order,
      ScriptedOrder.ride(
        RideState.driverAssigned,
        driver: _driver,
        assignedAt: DateTime.now(),
      ),
    );

    expect(find.text(S.tripAssignedTitle), findsOneWidget);
    expect(find.text('Moussa Traoré'), findsOneWidget);
    expect(find.text('4,8'), findsOneWidget);
    expect(find.text('Toyota Corolla • Grise'), findsOneWidget);
    expect(find.text('AB-1234-MD'), findsOneWidget);
    expect(find.text(S.pinTitle), findsOneWidget);
    for (final d in ['4', '8', '2', '1']) {
      expect(find.text(d), findsOneWidget);
    }
    expect(find.text(formatFcfa(2050)), findsOneWidget);
    expect(find.text(S.cancelRide), findsOneWidget);
  });

  testWidgets('Chauffeur arrivé : « Votre chauffeur est là » et PIN', (
    tester,
  ) async {
    final order = ScriptedOrder();
    await _openTrip(
      tester,
      order,
      ScriptedOrder.ride(RideState.driverArrived, driver: _driver),
    );
    expect(find.text(S.tripArrivedTitle), findsOneWidget);
    expect(find.text(S.pinTitle), findsOneWidget);
  });

  testWidgets('Course en cours : pas de PIN ni d\'annulation', (tester) async {
    final order = ScriptedOrder();
    await _openTrip(
      tester,
      order,
      ScriptedOrder.ride(RideState.inProgress, driver: _driver),
    );
    expect(find.text(S.tripInProgressTitle), findsOneWidget);
    expect(find.text(S.pinTitle), findsNothing);
    expect(find.text(S.cancelRide), findsNothing);
  });

  testWidgets('Carte : départ, arrivée puis chauffeur en direct', (
    tester,
  ) async {
    final map = FakeMapProvider();
    final order = ScriptedOrder();
    await _openTrip(
      tester,
      order,
      ScriptedOrder.ride(RideState.driverAssigned, driver: _driver),
      map: map,
    );
    expect(map.lastPins.length, 2);

    order.emitLocation(const GeoPoint(12.64, -8.01));
    await _pumpSome(tester);
    expect(map.lastPins.length, 3);
    expect(map.moves.last.lat, 12.64);
  });

  testWidgets('Annulation dans le délai gratuit : avertissement gratuit', (
    tester,
  ) async {
    final order = ScriptedOrder();
    await _openTrip(
      tester,
      order,
      ScriptedOrder.ride(
        RideState.driverAssigned,
        driver: _driver,
        assignedAt: DateTime.now(),
      ),
    );
    await tester.tap(find.text(S.cancelRide));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(S.cancelConfirmTitle), findsOneWidget);
    expect(find.text(S.cancelWarningFree), findsOneWidget);

    await tester.tap(find.text(S.cancelYes));
    await _pumpSome(tester);
    expect(order.cancelCalls, 1);
    expect(find.text(S.cancelledTitle), findsOneWidget);
  });

  testWidgets('Annulation hors délai : frais annoncés puis rappelés', (
    tester,
  ) async {
    final order = ScriptedOrder()..cancelFee = 500;
    await _openTrip(
      tester,
      order,
      ScriptedOrder.ride(
        RideState.driverAssigned,
        driver: _driver,
        assignedAt: DateTime.now().subtract(const Duration(minutes: 10)),
      ),
    );
    await tester.tap(find.text(S.cancelRide));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(S.cancelWarningFee(formatFcfa(500))), findsOneWidget);

    await tester.tap(find.text(S.cancelYes));
    await _pumpSome(tester);
    expect(find.text(S.cancelFeeCharged(formatFcfa(500))), findsOneWidget);
  });

  testWidgets('« Non, garder la course » ferme sans annuler', (tester) async {
    final order = ScriptedOrder();
    await _openTrip(
      tester,
      order,
      ScriptedOrder.ride(RideState.driverAssigned, driver: _driver),
    );
    await tester.tap(find.text(S.cancelRide));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(S.cancelKeep));
    await _pumpSome(tester);
    expect(order.cancelCalls, 0);
    expect(find.text(S.cancelConfirmTitle), findsNothing);
    expect(find.text(S.tripAssignedTitle), findsOneWidget);
  });

  testWidgets('Reprise : une course en cours s\'ouvre au démarrage', (
    tester,
  ) async {
    final order = ScriptedOrder()
      ..last = ScriptedOrder.ride(
        RideState.driverAssigned,
        driver: _driver,
        assignedAt: DateTime.now(),
      );
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [orderRepositoryProvider.overrideWithValue(order)],
    );
    await _pumpSome(tester);
    expect(find.text(S.tripAssignedTitle), findsOneWidget);
  });
}
