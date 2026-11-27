import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_chauffeur/core/map/map_provider.dart';
import 'package:yando_chauffeur/core/strings.dart';
import 'package:yando_chauffeur/data/fake_driver_repository.dart';
import 'package:yando_chauffeur/data/location_service.dart';
import 'package:yando_chauffeur/data/models.dart';
import 'package:yando_chauffeur/data/presence_repository.dart';
import 'package:yando_chauffeur/data/providers.dart';
import 'package:yando_chauffeur/features/home/online_controller.dart';

import 'helpers/fake_map.dart';
import 'helpers/pump.dart';

class _Env {
  final presence = FakePresenceRepository();
  final location = FakeLocationService();
  final map = FakeMapProvider();
}

Future<_Env> _open(
  WidgetTester tester, {
  LocationAccess access = LocationAccess.granted,
}) async {
  final env = _Env()..location.access = access;
  final driver = FakeDriverRepository();
  await pumpApp(
    tester,
    signedIn: true,
    map: env.map,
    overrides: [
      driverRepositoryProvider.overrideWithValue(driver),
      presenceRepositoryProvider.overrideWithValue(env.presence),
      locationServiceProvider.overrideWithValue(env.location),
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
  return env;
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

void main() {
  testWidgets('Accueil : hors ligne par défaut, prénom et gamme', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Moussa'), findsOneWidget);
    expect(find.text(S.offlineTitle), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);
    expect(find.text(S.goOnline), findsOneWidget);
    expect(find.byKey(const Key('fake-map')), findsOneWidget);
  });

  testWidgets('Passer en ligne : position envoyée, carte centrée', (
    tester,
  ) async {
    final env = await _open(tester);
    await tester.tap(find.text(S.goOnline));
    await tester.pump();
    await tester.pump();

    expect(env.presence.onlineCalls, 1);
    expect(find.text(S.onlineTitle), findsOneWidget);
    expect(find.text(S.goOffline), findsOneWidget);
    expect(env.map.lastPins.length, 1);
  });

  testWidgets('En ligne : une position toutes les 10 s', (tester) async {
    final env = await _open(tester);
    await tester.tap(find.text(S.goOnline));
    await tester.pump();
    await tester.pump();
    final start = env.presence.sent.length; // l'envoi initial

    await tester.pump(const Duration(seconds: 10));
    expect(env.presence.sent.length, start + 1);
    await tester.pump(const Duration(seconds: 10));
    expect(env.presence.sent.length, start + 2);
    // Pas d'envoi entre-temps.
    await tester.pump(const Duration(seconds: 5));
    expect(env.presence.sent.length, start + 2);
  });

  testWidgets('Pendant une course : une position toutes les 5 s', (
    tester,
  ) async {
    final env = await _open(tester);
    await tester.tap(find.text(S.goOnline));
    await tester.pump();
    await tester.pump();
    _container(tester).read(onlineProvider.notifier).setRideMode(true);
    final start = env.presence.sent.length;

    await tester.pump(const Duration(seconds: 10));
    expect(env.presence.sent.length, start + 2);
  });

  testWidgets('Le déplacement du chauffeur est suivi sur la carte', (
    tester,
  ) async {
    final env = await _open(tester);
    await tester.tap(find.text(S.goOnline));
    await tester.pump();
    await tester.pump();
    env.location.move(const GeoPoint(12.65, -8.01));
    await tester.pump();
    expect(env.map.moves.last.lat, 12.65);
  });

  testWidgets('Passer hors ligne : online false, plus d\'envoi', (
    tester,
  ) async {
    final env = await _open(tester);
    await tester.tap(find.text(S.goOnline));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text(S.goOffline));
    await tester.pump();
    await tester.pump();

    expect(env.presence.offlineCalls, 1);
    expect(find.text(S.offlineTitle), findsOneWidget);
    final n = env.presence.sent.length;
    await tester.pump(const Duration(seconds: 30));
    expect(env.presence.sent.length, n);
  });

  testWidgets('Localisation refusée : message, reste hors ligne', (
    tester,
  ) async {
    final env = await _open(tester, access: LocationAccess.denied);
    await tester.tap(find.text(S.goOnline));
    await tester.pump();
    await tester.pump();
    expect(find.text(S.problemPermission), findsOneWidget);
    expect(env.presence.onlineCalls, 0);
    expect(find.text(S.offlineTitle), findsOneWidget);
  });

  testWidgets('GPS éteint : message dédié', (tester) async {
    await _open(tester, access: LocationAccess.disabled);
    await tester.tap(find.text(S.goOnline));
    await tester.pump();
    await tester.pump();
    expect(find.text(S.problemGps), findsOneWidget);
  });
}
