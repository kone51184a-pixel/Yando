import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/format.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/core/widgets/buttons.dart';
import 'package:yando_passager/data/fake_repositories.dart';
import 'package:yando_passager/data/models.dart';
import 'package:yando_passager/data/order_models.dart';
import 'package:yando_passager/data/fake_order_repository.dart';
import 'package:yando_passager/data/providers.dart';

import 'helpers/pump.dart';

class _FeesPricing extends FakePricingRepository {
  @override
  Future<PriceEstimate> estimatePrice({
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
  }) async => const PriceEstimate(
    distanceKm: 4.8,
    durationMin: 14,
    prices: {RideCategory.standard: 2050},
    pendingFees: 500,
    mobileMoneyEnabled: false,
  );
}

class _FailingOrder extends FakeOrderRepository {
  _FailingOrder(this.error) : super(autoAdvance: false);
  final OrderException error;

  @override
  Future<CreatedRide> createRide({
    required Place pickup,
    required Place dropoff,
    required RideCategory category,
  }) async => throw error;
}

class _RecordingOrder extends FakeOrderRepository {
  _RecordingOrder() : super(autoAdvance: false);
  RideCategory? category;
  Place? dropoff;

  @override
  Future<CreatedRide> createRide({
    required Place pickup,
    required Place dropoff,
    required RideCategory category,
  }) {
    this.category = category;
    this.dropoff = dropoff;
    return super.createRide(
      pickup: pickup,
      dropoff: dropoff,
      category: category,
    );
  }
}

Future<void> _openOrderFromChip(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  await pumpApp(tester, signedIn: true, overrides: overrides);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tester.tap(find.text("Monument de l'Indépendance"));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Commande : gammes et prix du serveur, espèces', (tester) async {
    await _openOrderFromChip(tester);
    expect(find.text(S.chooseRide), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);
    expect(find.text('Confort'), findsOneWidget);
    expect(find.text('Moto Express'), findsOneWidget);
    expect(find.text(formatFcfa(2050)), findsOneWidget);
    expect(find.text(formatFcfa(2975)), findsOneWidget);
    expect(find.text(formatFcfa(1225)), findsOneWidget);
    expect(find.text(S.cash), findsOneWidget);
    expect(find.textContaining('Orange'), findsNothing);
    expect(find.text(S.pendingFeesTitle), findsNothing);
  });

  testWidgets('Commande : les frais d\'annulation en attente sont affichés', (
    tester,
  ) async {
    await _openOrderFromChip(
      tester,
      overrides: [pricingRepositoryProvider.overrideWithValue(_FeesPricing())],
    );
    expect(find.text(S.pendingFeesTitle), findsOneWidget);
    expect(find.text(formatFcfa(500)), findsOneWidget);
  });

  testWidgets('Commande : envoie la gamme choisie puis ouvre la course', (
    tester,
  ) async {
    final order = _RecordingOrder();
    await _openOrderFromChip(
      tester,
      overrides: [orderRepositoryProvider.overrideWithValue(order)],
    );
    await tester.tap(find.text('Confort'));
    await tester.pump();
    await tester.tap(find.text(S.order));
    await tester.pump(const Duration(seconds: 1));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(order.category, RideCategory.comfort);
    expect(order.dropoff?.landmarkId, 'monument-independance');
    // Écran de suivi de la course.
    expect(find.text(S.order), findsNothing);
    expect(find.text(S.searchingTitle), findsOneWidget);
  });

  testWidgets('Commande : point hors de Bamako -> message clair', (
    tester,
  ) async {
    await _openOrderFromChip(
      tester,
      overrides: [
        orderRepositoryProvider.overrideWithValue(
          _FailingOrder(const OrderException(OrderFailure.outOfRange)),
        ),
      ],
    );
    await tester.tap(find.text(S.order));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(S.orderOutOfRange), findsOneWidget);
    expect(find.text(S.order), findsOneWidget); // reste sur l'écran
  });

  testWidgets('Commande : course déjà en cours -> on l\'ouvre', (tester) async {
    await _openOrderFromChip(
      tester,
      overrides: [
        orderRepositoryProvider.overrideWithValue(
          _FailingOrder(
            const OrderException(OrderFailure.activeRide, rideId: 'deja-la'),
          ),
        ),
      ],
    );
    await tester.tap(find.text(S.order));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(S.rideNotFound), findsOneWidget);
  });

  testWidgets('Commande : recherche de lieu sans accents ni majuscules', (
    tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.chooseDestination));
    await tester.pumpAndSettle();

    expect(find.text('ACI 2000'), findsOneWidget);
    expect(find.text('Grand Marché'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'grand marche');
    await tester.pump();
    expect(find.text('Grand Marché'), findsOneWidget);
    expect(find.text('ACI 2000'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text(S.noPlaceFound), findsOneWidget);
  });

  testWidgets('Commande : « Changer » revient au choix du lieu', (
    tester,
  ) async {
    await _openOrderFromChip(tester);
    await tester.tap(find.text(S.changeDestination));
    await tester.pumpAndSettle();
    expect(find.text(S.searchPlace), findsOneWidget);
    expect(find.byType(PrimaryButton), findsNothing);
  });
}
