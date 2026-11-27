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

  /// « Mariam Traoré » -> « Mariam T. »
  String get shortName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.length > 1 ? '${parts.first} ${parts.last[0]}.' : parts.first;
  }

  /// « Mariam Traoré » -> « MT »
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    final a = parts.first[0];
    return (parts.length > 1 ? a + parts.last[0] : a).toUpperCase();
  }

  /// Numéro masqué : « +223 •• •• 00 00 ».
  String get maskedPhone {
    final tail = phone.length >= 4 ? phone.substring(phone.length - 4) : phone;
    return '+223 •• •• ${tail.substring(0, tail.length ~/ 2)} ${tail.substring(tail.length ~/ 2)}';
  }
}

class Landmark {
  const Landmark({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
  });
  final String id;
  final String name;
  final double lat;
  final double lng;
}

/// Réponse de `estimatePrice`. Les prix viennent du serveur : jamais calculés dans l'app.
class PriceEstimate {
  const PriceEstimate({
    required this.distanceKm,
    required this.durationMin,
    required this.prices,
    required this.pendingFees,
    required this.mobileMoneyEnabled,
  });

  final double distanceKm;
  final int durationMin;
  final Map<RideCategory, int> prices;

  /// Frais d'annulation à payer avec la prochaine course (FCFA).
  final int pendingFees;

  /// Tant que c'est `false`, Orange/Moov Money restent masqués.
  final bool mobileMoneyEnabled;
}

/// Nom provisoire donné à la création du profil, avant que le passager
/// ne saisisse le sien (écran « Votre nom »).
const defaultPassengerName = 'Passager';
