import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/data/providers.dart';
import 'package:yando_passager/data/ride_models.dart';

import 'fake_map.dart';
import 'pump.dart';
import 'scripted_order.dart';

/// Quelques images, sans `pumpAndSettle` (les minuteurs ne s'arrêtent jamais).
Future<void> pumpFrames(WidgetTester tester, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Commande une course depuis l'accueil, puis amène le suivi à [ride].
Future<void> openRide(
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
  await pumpFrames(tester);
  order.emit(ride);
  await pumpFrames(tester);
}
