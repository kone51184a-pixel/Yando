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
  @override
  Future<UserProfile> getProfile() async {
    await Future<void>.delayed(_delay);
    return const UserProfile(name: 'Mariam Traoré', phone: '70000000');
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
      Landmark(id: 'l1', name: "Monument de l'Indépendance"),
      Landmark(id: 'l2', name: 'ACI 2000'),
      Landmark(id: 'l3', name: 'Grand Marché'),
      Landmark(id: 'l4', name: 'Aéroport de Bamako-Sénou'),
    ];
  }
}
