import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_chauffeur/core/format.dart';
import 'package:yando_chauffeur/core/strings.dart';
import 'package:yando_chauffeur/core/widgets/buttons.dart';
import 'package:yando_chauffeur/data/fake_driver_repository.dart';
import 'package:yando_chauffeur/data/models.dart';
import 'package:yando_chauffeur/data/providers.dart';
import 'package:yando_chauffeur/data/ride_models.dart';
import 'package:yando_chauffeur/data/ride_repository.dart';

import 'helpers/pump.dart';

DriverRide _ride(DriverRideState s) => DriverRide(
  id: 'r1',
  state: s,
  pickup: const RidePlace(lat: 12.64, lng: -8.0, label: 'Grand Marché'),
  dropoff: const RidePlace(lat: 12.62, lng: -8.02, label: 'ACI 2000'),
  price: 1375,
  feesDue: 500,
  passengerName: 'Awa Diallo',
);

class _Env {
  final rides = FakeRideRepository();
  final driver = FakeDriverRepository();
}

/// Ouvre l'app avec un chauffeur validé qui a une course en cours.
Future<_Env> _open(WidgetTester tester, DriverRideState state) async {
  final env = _Env();
  await pumpApp(
    tester,
    signedIn: true,
    overrides: [
      driverRepositoryProvider.overrideWithValue(env.driver),
      rideRepositoryProvider.overrideWithValue(env.rides),
    ],
  );
  env.rides.emitRide(_ride(state));
  env.driver.emit(
    const DriverAccount(
      status: DriverStatus.approved,
      name: 'Moussa Traoré',
      vehicleClass: VehicleClass.standard,
      currentRideId: 'r1',
    ),
  );
  await tester.pump();
  await tester.pump();
  return env;
}

PrimaryButton _primary(WidgetTester t) =>
    t.widget<PrimaryButton>(find.byType(PrimaryButton).first);

void main() {
  testWidgets('En route : passager, départ, « Je suis arrivé »', (
    tester,
  ) async {
    final env = await _open(tester, DriverRideState.driverAssigned);
    expect(find.text(S.toPassengerTitle), findsOneWidget);
    expect(find.text('Awa Diallo'), findsOneWidget);
    expect(find.text('Grand Marché'), findsOneWidget);
    expect(find.text(S.cancelRide), findsOneWidget);

    await tester.tap(find.text(S.iArrived));
    await tester.pump();
    await tester.pump();
    expect(env.rides.calls, ['arrived']);
  });

  testWidgets('Arrivé : le bouton attend les 4 chiffres, puis démarre', (
    tester,
  ) async {
    final env = await _open(tester, DriverRideState.driverArrived);
    expect(find.text(S.passengerHere), findsOneWidget);
    expect(find.text(S.askPin), findsOneWidget);
    expect(_primary(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '482');
    await tester.pump();
    expect(_primary(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '4821');
    await tester.pump();
    expect(_primary(tester).onPressed, isNotNull);
    await tester.tap(find.text(S.startRide));
    await tester.pump();
    await tester.pump();
    expect(env.rides.calls, ['start:4821']);
  });

  testWidgets('Mauvais PIN : message, le champ est vidé', (tester) async {
    final env = await _open(tester, DriverRideState.driverArrived);
    await tester.enterText(find.byType(TextField), '1111');
    await tester.pump();
    await tester.tap(find.text(S.startRide));
    await tester.pump();
    await tester.pump();

    expect(find.text(S.pinWrong), findsOneWidget);
    expect(env.rides.calls, isEmpty);
    expect(_primary(tester).onPressed, isNull); // champ vidé
  });

  testWidgets('Trop d\'essais : message dédié', (tester) async {
    final env = await _open(tester, DriverRideState.driverArrived);
    env.rides.pinFailure = PinFailure.tooMany;
    await tester.enterText(find.byType(TextField), '4821');
    await tester.pump();
    await tester.tap(find.text(S.startRide));
    await tester.pump();
    await tester.pump();
    expect(find.text(S.pinTooMany), findsOneWidget);
  });

  testWidgets('En cours : arrivée affichée, pas d\'annulation', (tester) async {
    await _open(tester, DriverRideState.inProgress);
    expect(find.text(S.rideInProgress), findsOneWidget);
    expect(find.text('ACI 2000'), findsOneWidget);
    expect(find.text(S.finishRide), findsOneWidget);
    expect(find.text(S.cancelRide), findsNothing);
  });

  testWidgets('Fin de course : montant à encaisser, détail et gain', (
    tester,
  ) async {
    final env = await _open(tester, DriverRideState.inProgress);
    env.rides.result = const CompleteResult(
      price: 1375,
      feesDue: 500,
      totalToCollect: 1875,
      driverEarnings: 1169,
    );
    await tester.tap(find.text(S.finishRide));
    await tester.pump();
    await tester.pump();

    expect(env.rides.calls, ['complete']);
    expect(find.text(S.collectTitle), findsOneWidget);
    // Montant à encaisser = totalToCollect fourni par le serveur.
    expect(find.text(formatFcfa(1875)), findsOneWidget);
    expect(find.text(formatFcfa(1375)), findsOneWidget);
    expect(find.text(S.pendingFeesLine), findsOneWidget);
    expect(find.text(formatFcfa(500)), findsOneWidget);
    expect(find.text(formatFcfa(1169)), findsOneWidget);

    // La course quitte le dossier : le montant reste affiché jusqu'au retour.
    env.driver.emit(
      const DriverAccount(
        status: DriverStatus.approved,
        name: 'Moussa Traoré',
        vehicleClass: VehicleClass.standard,
      ),
    );
    await tester.pump();
    expect(find.text(S.collectTitle), findsOneWidget);

    await tester.tap(find.text(S.backToHome));
    await tester.pump();
    await tester.pump();
    expect(find.text(S.collectTitle), findsNothing);
    expect(find.text(S.goOnline), findsOneWidget);
  });

  testWidgets('Annuler : confirmation puis cancelRide', (tester) async {
    final env = await _open(tester, DriverRideState.driverAssigned);
    await tester.tap(find.text(S.cancelRide));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(S.cancelRideTitle), findsOneWidget);
    await tester.tap(find.text(S.cancelYes));
    await tester.pump();
    await tester.pump();
    expect(env.rides.calls, ['cancel']);
  });

  testWidgets('« Non, garder la course » n\'annule pas', (tester) async {
    final env = await _open(tester, DriverRideState.driverAssigned);
    await tester.tap(find.text(S.cancelRide));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(S.cancelKeep));
    await tester.pump(const Duration(seconds: 1));
    expect(env.rides.calls, isEmpty);
    expect(find.text(S.toPassengerTitle), findsOneWidget);
  });

  testWidgets('Réseau coupé : message clair', (tester) async {
    final env = await _open(tester, DriverRideState.driverAssigned);
    env.rides.failOther = true;
    await tester.tap(find.text(S.iArrived));
    await tester.pump();
    await tester.pump();
    expect(find.text(S.rideActionError), findsOneWidget);
  });
}
