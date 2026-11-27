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

RideOffer _offer({Duration left = const Duration(seconds: 15)}) => RideOffer(
  rideId: 'r1',
  pickup: const RidePlace(lat: 12.64, lng: -8.0, label: 'Grand Marché'),
  dropoff: const RidePlace(lat: 12.62, lng: -8.02, label: 'ACI 2000'),
  price: 1375,
  expiresAt: DateTime.now().add(left),
  distanceKm: 0.8,
);

Future<FakeRideRepository> _open(WidgetTester tester) async {
  final rides = FakeRideRepository();
  final driver = FakeDriverRepository();
  await pumpApp(
    tester,
    signedIn: true,
    overrides: [
      driverRepositoryProvider.overrideWithValue(driver),
      rideRepositoryProvider.overrideWithValue(rides),
    ],
  );
  driver.emit(
    const DriverAccount(
      status: DriverStatus.approved,
      name: 'Moussa Traoré',
      vehicleClass: VehicleClass.standard,
    ),
  );
  await tester.pump();
  await tester.pump();
  return rides;
}

void main() {
  testWidgets('Offre : trajet, prix, distance et compte à rebours', (
    tester,
  ) async {
    final rides = await _open(tester);
    expect(find.text(S.newRide), findsNothing);

    rides.emitOffer(_offer());
    await tester.pump();
    await tester.pump();

    expect(find.text(S.newRide), findsOneWidget);
    expect(find.text('Grand Marché'), findsOneWidget);
    expect(find.text('ACI 2000'), findsOneWidget);
    expect(find.text(formatFcfa(1375)), findsOneWidget);
    expect(find.text(S.awayKm('0,8')), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d+ s$')), findsOneWidget);
    expect(find.text(S.accept), findsOneWidget);
    expect(find.text(S.decline), findsOneWidget);
    // La carte de statut cède la place à l'offre.
    expect(find.text(S.goOnline), findsNothing);
  });

  testWidgets('Accepter : acceptRide appelé, l\'offre disparaît', (
    tester,
  ) async {
    final rides = await _open(tester);
    rides.emitOffer(_offer());
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text(S.accept));
    await tester.pump();
    await tester.pump();

    expect(rides.accepted, ['r1']);
    expect(find.text(S.newRide), findsNothing);
  });

  testWidgets('Refuser : declineRide appelé', (tester) async {
    final rides = await _open(tester);
    rides.emitOffer(_offer());
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text(S.decline));
    await tester.pump();
    await tester.pump();

    expect(rides.declined, ['r1']);
    expect(find.text(S.newRide), findsNothing);
  });

  testWidgets('Délai dépassé côté serveur : message clair', (tester) async {
    final rides = await _open(tester)
      ..acceptExpires = true;
    rides.emitOffer(_offer());
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text(S.accept));
    await tester.pump();
    await tester.pump();

    expect(find.text(S.offerExpired), findsOneWidget);
    expect(rides.accepted, isEmpty);
  });

  testWidgets('Réseau coupé : message, on reste sur l\'offre', (tester) async {
    final rides = await _open(tester)
      ..failOther = true;
    rides.emitOffer(_offer());
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text(S.accept));
    await tester.pump();
    await tester.pump();
    expect(find.text(S.offerFailed), findsOneWidget);
    expect(find.text(S.newRide), findsOneWidget);
  });

  testWidgets('Offre expirée : « Accepter » désactivé', (tester) async {
    final rides = await _open(tester);
    rides.emitOffer(_offer(left: const Duration(seconds: -2)));
    await tester.pump();
    await tester.pump();
    final accept = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
    expect(accept.onPressed, isNull);
    expect(find.text('—'), findsOneWidget);
  });
}
