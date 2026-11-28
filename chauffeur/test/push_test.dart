import 'package:flutter_test/flutter_test.dart';
import 'package:yando_chauffeur/data/fake_driver_repository.dart';
import 'package:yando_chauffeur/data/models.dart';
import 'package:yando_chauffeur/data/providers.dart';
import 'package:yando_chauffeur/data/push_service.dart';

import 'helpers/pump.dart';

void main() {
  const account = DriverAccount(
    status: DriverStatus.approved,
    name: 'Moussa Traoré',
    vehicleClass: VehicleClass.standard,
  );

  testWidgets('Le token FCM est enregistré, puis renouvelé', (tester) async {
    final driver = FakeDriverRepository();
    final push = FakePushService(token: 'tok-1');
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [
        driverRepositoryProvider.overrideWithValue(driver),
        pushServiceProvider.overrideWithValue(push),
      ],
    );
    driver.emit(account);
    await tester.pump();
    await tester.pump();
    expect(push.startCount, 1);
    expect(driver.savedToken, 'tok-1');

    push.refresh('tok-2');
    await tester.pump();
    expect(driver.savedToken, 'tok-2');

    // Le dossier change : on ne redemande pas l'autorisation.
    driver.emit(account);
    await tester.pump();
    expect(push.startCount, 1);
  });

  testWidgets('Sans notification (refus, pas de token) : l\'app fonctionne', (
    tester,
  ) async {
    final driver = FakeDriverRepository();
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [
        driverRepositoryProvider.overrideWithValue(driver),
        pushServiceProvider.overrideWithValue(FakePushService(token: null)),
      ],
    );
    driver.emit(account);
    await tester.pump();
    await tester.pump();
    expect(driver.savedToken, isNull);
    expect(tester.takeException(), isNull);
  });
}
