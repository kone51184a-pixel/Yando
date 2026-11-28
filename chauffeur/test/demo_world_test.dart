import 'package:flutter_test/flutter_test.dart';
import 'package:yando_chauffeur/data/demo_world.dart';
import 'package:yando_chauffeur/data/geo_point.dart';
import 'package:yando_chauffeur/data/models.dart';
import 'package:yando_chauffeur/data/ride_models.dart';

void main() {
  testWidgets('Parcours de démonstration complet, sans Firebase', (
    tester,
  ) async {
    final w = DemoWorld();
    w.driver.emit(
      const DriverAccount(
        status: DriverStatus.approved,
        name: 'Moussa Traoré',
        vehicleClass: VehicleClass.standard,
        commissionDue: 450,
      ),
    );

    // Hors ligne : aucune offre.
    RideOffer? offer;
    w.rides.watchOffer().listen((o) => offer = o);
    await tester.pump(const Duration(seconds: 10));
    expect(offer, isNull);

    // En ligne : une offre arrive après 6 s.
    final on = w.presence.setOnline(
      VehicleClass.standard,
      const GeoPoint(12.6497, -8.0003),
    );
    await tester.pump();
    await on;
    await tester.pump(const Duration(seconds: 7));
    expect(offer, isNotNull);
    expect(offer!.price, 1750);

    // Accepter : la course apparaît dans le dossier.
    final accept = w.rides.acceptRide(offer!.rideId);
    await tester.pump(const Duration(seconds: 1));
    await accept;
    expect(offer, isNull);
    expect(w.driver.account!.currentRideId, isNotNull);
    final id = w.driver.account!.currentRideId!;
    DriverRide? ride;
    w.rides.watchRide(id).listen((r) => ride = r);
    await tester.pump();
    expect(ride!.state, DriverRideState.driverAssigned);

    final arrived = w.rides.arrived(id);
    await tester.pump(const Duration(seconds: 1));
    await arrived;
    await tester.pump();
    expect(ride!.state, DriverRideState.driverArrived);

    // Mauvais PIN refusé, bon PIN accepté.
    final bad = expectLater(
      w.rides.startRide(id, '0000'),
      throwsA(isA<PinException>()),
    );
    await tester.pump(const Duration(seconds: 1));
    await bad;
    final good = w.rides.startRide(id, '4821');
    await tester.pump(const Duration(seconds: 1));
    await good;
    await tester.pump();
    expect(ride!.state, DriverRideState.inProgress);

    // Fin : montant à encaisser, puis gains et commission avancent.
    final done = w.rides.completeRide(id);
    await tester.pump(const Duration(seconds: 1));
    final result = await done;
    expect(result.totalToCollect, 1750);
    await tester.pump(const Duration(seconds: 2));
    expect(w.driver.account!.currentRideId, isNull);
    expect(w.driver.account!.commissionDue, 450 + 263);
    DayStats? stats;
    w.earnings.watchToday().listen((s) => stats = s);
    await tester.pump();
    expect(stats!.rides, 4);
    expect(stats!.earnings, 4200 + 1487);

    // Hors ligne : plus d'offre.
    await w.presence.setOffline();
    await tester.pump(const Duration(seconds: 30));
    expect(offer, isNull);
  });
}
