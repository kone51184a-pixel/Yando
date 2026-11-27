import 'dart:async';

import 'models.dart';
import 'repositories.dart';

const _delay = Duration(milliseconds: 400);

class FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<bool>.broadcast();
  bool _signedIn = false;

  @override
  bool get isSignedIn => _signedIn;

  @override
  Stream<bool> get signedInChanges => _controller.stream;

  @override
  Future<void> sendCode(String phone) async => Future<void>.delayed(_delay);

  @override
  Future<void> verifyCode(String code) async {
    await Future<void>.delayed(_delay);
    _signedIn = true;
    _controller.add(true);
  }

  @override
  Future<void> deleteAccount() async => Future<void>.delayed(_delay);

  @override
  Future<void> signOut() async {
    _signedIn = false;
    _controller.add(false);
  }
}

class FakeProfileRepository implements ProfileRepository {
  String _name = 'Mariam Traoré';

  @override
  Future<UserProfile> getProfile() async {
    await Future<void>.delayed(_delay);
    return UserProfile(name: _name, phone: '70000000');
  }

  final _changes = StreamController<UserProfile>.broadcast();

  @override
  Stream<UserProfile> watchProfile() => Stream<UserProfile>.multi((sink) {
    getProfile().then(sink.add);
    final sub = _changes.stream.listen(sink.add);
    sink.onCancel = sub.cancel;
  });

  @override
  Future<void> updateName(String name) async {
    await Future<void>.delayed(_delay);
    _name = name;
    _changes.add(UserProfile(name: _name, phone: '70000000'));
  }
}

class FakeRidesRepository implements RidesRepository {
  @override
  Future<List<Ride>> listRides() async {
    await Future<void>.delayed(_delay);
    final now = DateTime.now();
    return [
      Ride(
        id: 'r1',
        pickup: 'ACI 2000',
        dropoff: 'Badalabougou',
        category: RideCategory.standard,
        createdAt: DateTime(now.year, now.month, now.day, 9, 42),
        amount: 1850,
        status: RideStatus.completed,
      ),
      Ride(
        id: 'r2',
        pickup: 'Grand Marché',
        dropoff: 'Hamdallaye',
        category: RideCategory.comfort,
        createdAt: DateTime(now.year, 6, 12, 17, 20),
        amount: 2275,
        status: RideStatus.completed,
      ),
      Ride(
        id: 'r3',
        pickup: 'Kalaban Coura',
        dropoff: 'Centre-ville',
        category: RideCategory.motoExpress,
        createdAt: DateTime(now.year, 6, 10, 8, 15),
        amount: 1550,
        status: RideStatus.cancelled,
      ),
    ];
  }

  @override
  Future<MonthSummary> monthSummary() async {
    await Future<void>.delayed(_delay);
    return const MonthSummary(count: 7, total: 12450);
  }
}

class FakeLandmarksRepository implements LandmarksRepository {
  @override
  Future<List<Landmark>> listLandmarks() async {
    await Future<void>.delayed(_delay);
    return const [
      Landmark(
        id: 'monument-independance',
        name: "Monument de l'Indépendance",
        lat: 12.6386,
        lng: -7.9925,
      ),
      Landmark(id: 'aci-2000', name: 'ACI 2000', lat: 12.6230, lng: -8.0230),
      Landmark(
        id: 'grand-marche',
        name: 'Grand Marché',
        lat: 12.6497,
        lng: -8.0003,
      ),
      Landmark(
        id: 'aeroport-senou',
        name: 'Aéroport Modibo Keïta (Senou)',
        lat: 12.5335,
        lng: -7.9499,
      ),
    ];
  }
}

class FakePricingRepository implements PricingRepository {
  @override
  Future<PriceEstimate> estimatePrice({
    required double pickupLat,
    required double pickupLng,
    required double dropoffLat,
    required double dropoffLng,
  }) async {
    await Future<void>.delayed(_delay);
    return const PriceEstimate(
      distanceKm: 4.8,
      durationMin: 14,
      prices: {
        RideCategory.motoExpress: 1225,
        RideCategory.standard: 2050,
        RideCategory.comfort: 2975,
      },
      pendingFees: 0,
      mobileMoneyEnabled: false,
    );
  }
}
