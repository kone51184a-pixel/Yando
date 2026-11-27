/// Gammes de véhicule (`vehicleClass` dans docs/API.md).
enum VehicleClass {
  moto('moto', 'Moto Express'),
  standard('standard', 'Standard'),
  comfort('confort', 'Confort');

  const VehicleClass(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static VehicleClass? parse(String? s) {
    for (final v in values) {
      if (v.apiValue == s) return v;
    }
    return null;
  }
}

/// Statut du dossier chauffeur (`drivers/{uid}.status`).
enum DriverStatus {
  pending,
  approved,
  rejected,
  suspended;

  static DriverStatus? parse(String? s) => switch (s) {
    'pending' => pending,
    'approved' => approved,
    'rejected' => rejected,
    'suspended' => suspended,
    _ => null,
  };
}

/// Le dossier du chauffeur, tel que lu dans `drivers/{uid}`.
class DriverAccount {
  const DriverAccount({
    required this.status,
    required this.name,
    this.vehicleClass,
    this.reason,
    this.commissionDue = 0,
    this.currentRideId,
  });

  final DriverStatus status;
  final String name;
  final VehicleClass? vehicleClass;

  /// Motif du refus ou de la suspension, s'il y en a un.
  final String? reason;

  /// Commission à reverser (FCFA), pour l'écran des gains.
  final int commissionDue;

  /// Course en cours (`drivers/{uid}.currentRideId`).
  final String? currentRideId;
}

/// Les pièces à fournir à l'inscription.
enum DocKind {
  license('permis', true),
  idCard('identite', true),
  vehicleDocs('vehicule', true),
  profilePhoto('photo', false);

  const DocKind(this.fileName, this.required);

  /// Nom de fichier dans Storage (sans extension).
  final String fileName;
  final bool required;
}

/// Une photo choisie (octets déjà compressés en JPEG).
class PickedPhoto {
  const PickedPhoto({required this.bytes, this.name = 'photo.jpg'});
  final List<int> bytes;
  final String name;
}

/// Formulaire d'inscription chauffeur.
class DriverRegistration {
  const DriverRegistration({
    required this.name,
    required this.vehicleClass,
    required this.model,
    required this.color,
    required this.plate,
    required this.photos,
  });

  final String name;
  final VehicleClass vehicleClass;
  final String model;
  final String color;
  final String plate;
  final Map<DocKind, PickedPhoto> photos;
}
