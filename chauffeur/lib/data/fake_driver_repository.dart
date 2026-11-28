import 'dart:convert';

import 'dart:async';

import 'driver_repository.dart';
import 'models.dart';

/// Dossier fictif : l'inscription crée un dossier « en attente ».
/// [approveAfter] : le valide tout seul (démonstration).
class FakeDriverRepository implements DriverRepository {
  FakeDriverRepository({this.approveAfter, this.commissionDueOnApproval = 0});

  final Duration? approveAfter;

  /// Commission à reverser affichée une fois le dossier validé (démonstration).
  final int commissionDueOnApproval;
  final _controller = StreamController<DriverAccount?>.broadcast();
  DriverAccount? _account;

  /// Dernier formulaire reçu (pour les tests).
  DriverRegistration? lastRegistration;

  /// Dossier actuel (démonstration : pour y ajouter une course en cours).
  DriverAccount? get account => _account;

  void emit(DriverAccount? a) {
    _account = a;
    _controller.add(a);
  }

  @override
  Stream<DriverAccount?> watchAccount() => Stream<DriverAccount?>.multi((sink) {
    sink.add(_account);
    final sub = _controller.stream.listen(sink.add);
    sink.onCancel = sub.cancel;
  });

  @override
  Future<void> register(DriverRegistration r) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    lastRegistration = r;
    emit(
      DriverAccount(
        status: DriverStatus.pending,
        name: r.name,
        vehicleClass: r.vehicleClass,
      ),
    );
    if (approveAfter != null) {
      Timer(approveAfter!, () {
        emit(
          DriverAccount(
            status: DriverStatus.approved,
            name: r.name,
            vehicleClass: r.vehicleClass,
            commissionDue: commissionDueOnApproval,
          ),
        );
      });
    }
  }

  @override
  Future<void> refreshClaims() async {}

  /// Dernier token reçu (pour les tests).
  String? savedToken;

  @override
  Future<void> saveFcmToken(String token) async => savedToken = token;
}

/// Choix de photo fictif : renvoie toujours une petite image.
class FakePhotoPicker implements PhotoPicker {
  int calls = 0;

  @override
  Future<PickedPhoto?> pick() async {
    calls++;
    return PickedPhoto(bytes: List<int>.filled(16, 1), name: 'photo$calls.jpg');
  }
}

/// Petite image JPEG 1×1, pour tester l'envoi des documents sans appareil photo.
class GeneratedPhotoPicker implements PhotoPicker {
  static final _jpeg = base64Decode(
    '/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAP//////////////////////////////////'
    '////////////////////////////////////////////////////wgALCAABAAEBAREA'
    '/8QAFBABAAAAAAAAAAAAAAAAAAAAAP/aAAgBAQABPxA=',
  );

  @override
  Future<PickedPhoto?> pick() async =>
      PickedPhoto(bytes: _jpeg, name: 'photo-test.jpg');
}
