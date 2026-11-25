enum RideStatus { completed, cancelled }

enum RideCategory {
  standard('Standard'),
  comfort('Confort'),
  motoExpress('Moto Express');

  const RideCategory(this.label);
  final String label;
}

class Ride {
  const Ride({
    required this.id,
    required this.pickup,
    required this.dropoff,
    required this.category,
    required this.createdAt,
    required this.amount,
    required this.status,
  });

  final String id;
  final String pickup;
  final String dropoff;
  final RideCategory category;
  final DateTime createdAt;

  /// Montant en FCFA, fourni par le serveur (jamais recalculé dans l'app).
  final int amount;
  final RideStatus status;
}

class MonthSummary {
  const MonthSummary({required this.count, required this.total});
  final int count;
  final int total;
}

class UserProfile {
  const UserProfile({required this.name, required this.phone});
  final String name;

  /// Numéro national, 8 chiffres (sans +223).
  final String phone;

  String get firstName => name.split(' ').first;
}

class Landmark {
  const Landmark({required this.id, required this.name});
  final String id;
  final String name;
}
