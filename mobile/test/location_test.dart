import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/format.dart';
import 'package:yando_passager/core/map/map_provider.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/core/widgets/buttons.dart';
import 'package:yando_passager/data/fake_order_repository.dart';
import 'package:yando_passager/data/location_service.dart';
import 'package:yando_passager/data/models.dart';
import 'package:yando_passager/data/order_models.dart';
import 'package:yando_passager/data/providers.dart';

import 'helpers/fake_map.dart';
import 'helpers/pump.dart';

class _Recording extends FakeOrderRepository {
  _Recording() : super(autoAdvance: false);
  Place? pickup;

  @override
  Future<CreatedRide> createRide({
    required Place pickup,
    required Place dropoff,
    required RideCategory category,
  }) {
    this.pickup = pickup;
    return super.createRide(
      pickup: pickup,
      dropoff: dropoff,
      category: category,
    );
  }
}

Future<void> _openOrder(
  WidgetTester tester,
  FakeLocationService loc, {
  List<Override> extra = const [],
  FakeMapProvider? map,
}) async {
  await pumpApp(
    tester,
    signedIn: true,
    map: map,
    overrides: [locationServiceProvider.overrideWithValue(loc), ...extra],
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  await tester.tap(find.text("Monument de l'Indépendance"));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

PrimaryButton _order(WidgetTester t) =>
    t.widget<PrimaryButton>(find.byType(PrimaryButton));

void main() {
  testWidgets('Le départ envoyé est la vraie position du passager', (
    tester,
  ) async {
    final loc = FakeLocationService()
      ..position = const GeoPoint(12.6001, -8.0202);
    final order = _Recording();
    await _openOrder(
      tester,
      loc,
      extra: [orderRepositoryProvider.overrideWithValue(order)],
    );
    expect(find.text(formatFcfa(2050)), findsOneWidget); // prix chargés
    await tester.tap(find.text(S.order));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(order.pickup?.lat, 12.6001);
    expect(order.pickup?.lng, -8.0202);
    expect(order.pickup?.label, S.myPosition);
  });

  testWidgets('Localisation refusée : message clair, commande impossible', (
    tester,
  ) async {
    final loc = FakeLocationService(access: LocationAccess.denied);
    await _openOrder(tester, loc);
    expect(find.text(S.positionDenied), findsOneWidget);
    expect(_order(tester).onPressed, isNull);
    expect(find.text('Standard'), findsNothing); // pas de prix sans départ
    expect(find.text(S.openSettings), findsNothing);
  });

  testWidgets('Réessayer après autorisation : les prix apparaissent', (
    tester,
  ) async {
    final loc = FakeLocationService(access: LocationAccess.denied);
    await _openOrder(tester, loc);
    loc.access = LocationAccess.granted;
    await tester.tap(find.text(S.retry));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(S.positionDenied), findsNothing);
    expect(find.text('Standard'), findsOneWidget);
    expect(_order(tester).onPressed, isNotNull);
  });

  testWidgets('Refus définitif : bouton vers les réglages du téléphone', (
    tester,
  ) async {
    final loc = FakeLocationService(access: LocationAccess.deniedForever);
    await _openOrder(tester, loc);
    expect(find.text(S.positionDeniedForever), findsOneWidget);
    await tester.tap(find.text(S.openSettings));
    expect(loc.settingsOpened, 1);
  });

  testWidgets('GPS éteint : message dédié', (tester) async {
    await _openOrder(
      tester,
      FakeLocationService(access: LocationAccess.disabled),
    );
    expect(find.text(S.positionGpsOff), findsOneWidget);
  });

  testWidgets('Position introuvable : message dédié', (tester) async {
    await _openOrder(tester, FakeLocationService()..fail = true);
    expect(find.text(S.positionUnavailable), findsOneWidget);
  });

  testWidgets('Accueil : départ sur la carte à la vraie position, recentrage', (
    tester,
  ) async {
    final loc = FakeLocationService()
      ..position = const GeoPoint(12.6001, -8.0202);
    final map = FakeMapProvider();
    await pumpApp(
      tester,
      signedIn: true,
      map: map,
      overrides: [locationServiceProvider.overrideWithValue(loc)],
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(map.lastPins.first.point.lat, 12.6001);
    // La carte s'est centrée sur la position.
    expect(map.moves.last.lat, 12.6001);

    // « Recentrer sur ma position » (lien du bas).
    map.moves.clear();
    await tester.tap(find.text(S.recenter));
    await tester.pump();
    expect(map.moves.last.lat, 12.6001);
  });

  testWidgets('Accueil sans autorisation : pas de faux départ sur la carte', (
    tester,
  ) async {
    final map = FakeMapProvider();
    await pumpApp(
      tester,
      signedIn: true,
      map: map,
      overrides: [
        locationServiceProvider.overrideWithValue(
          FakeLocationService(access: LocationAccess.denied),
        ),
      ],
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(map.lastPins, isEmpty);
    // « Recentrer » retombe sur le centre de Bamako, sans planter.
    await tester.tap(find.text(S.recenter));
    await tester.pump();
    expect(map.moves.last.lat, bamakoCenter.lat);
  });
}
