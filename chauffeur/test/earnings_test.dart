import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_chauffeur/core/format.dart';
import 'package:yando_chauffeur/core/strings.dart';
import 'package:yando_chauffeur/data/earnings_repository.dart';
import 'package:yando_chauffeur/data/fake_driver_repository.dart';
import 'package:yando_chauffeur/data/models.dart';
import 'package:yando_chauffeur/data/providers.dart';
import 'package:yando_chauffeur/data/ride_models.dart';

import 'helpers/pump.dart';

Future<void> _openEarnings(
  WidgetTester tester, {
  required int commissionDue,
  required FakeEarningsRepository earnings,
}) async {
  final driver = FakeDriverRepository();
  await pumpApp(
    tester,
    signedIn: true,
    overrides: [
      driverRepositoryProvider.overrideWithValue(driver),
      earningsRepositoryProvider.overrideWithValue(earnings),
    ],
  );
  driver.emit(
    DriverAccount(
      status: DriverStatus.approved,
      name: 'Moussa Traoré',
      vehicleClass: VehicleClass.standard,
      commissionDue: commissionDue,
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.tap(find.text(S.myEarnings));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Gains du jour, commission à reverser et versements', (
    tester,
  ) async {
    await _openEarnings(
      tester,
      commissionDue: 2500,
      earnings: FakeEarningsRepository(
        today: const DayStats(rides: 3, earnings: 4200, tips: 200),
        payments: [
          CommissionPayment(
            amount: 1000,
            createdAt: DateTime(2026, 6, 12, 17, 20),
            balanceAfter: 2500,
          ),
        ],
      ),
    );
    expect(find.text(S.todayLabel), findsOneWidget);
    expect(find.text(formatFcfa(4200)), findsOneWidget);
    expect(find.text(S.ridesCount(3)), findsOneWidget);
    expect(find.textContaining(S.tipsLine), findsOneWidget);

    expect(find.text(S.commissionTitle), findsOneWidget);
    expect(find.text(formatFcfa(2500)), findsWidgets);
    expect(find.text(S.commissionHint), findsOneWidget);

    expect(find.text(S.paymentsTitle), findsOneWidget);
    expect(find.text('12 juin, 17:20'), findsOneWidget);
    expect(find.text(formatFcfa(1000)), findsOneWidget);
  });

  testWidgets('Rien à reverser, aucun versement', (tester) async {
    await _openEarnings(
      tester,
      commissionDue: 0,
      earnings: FakeEarningsRepository(
        today: const DayStats(),
        payments: const [],
      ),
    );
    expect(find.text(S.commissionNone), findsOneWidget);
    expect(find.text(S.paymentsNone), findsOneWidget);
    expect(find.text(S.ridesCount(0)), findsOneWidget);
    expect(find.textContaining(S.tipsLine), findsNothing);
  });

  testWidgets('Le bouton retour revient à l\'accueil', (tester) async {
    await _openEarnings(
      tester,
      commissionDue: 0,
      earnings: FakeEarningsRepository(),
    );
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text(S.goOnline), findsOneWidget);
  });
}
