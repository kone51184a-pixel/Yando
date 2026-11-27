import 'dart:async';

import 'ride_models.dart';

/// Gains du chauffeur et historique des versements de commission.
abstract interface class EarningsRepository {
  /// Gains d'aujourd'hui (jour UTC = jour de Bamako), en temps réel.
  Stream<DayStats> watchToday();

  /// Derniers versements de commission (du plus récent au plus ancien).
  Stream<List<CommissionPayment>> watchPayments();
}

/// Dépôt fictif piloté à la main (tests et démonstration).
class FakeEarningsRepository implements EarningsRepository {
  FakeEarningsRepository({
    this.today = const DayStats(rides: 3, earnings: 4200),
    this.payments = const [],
  });

  DayStats today;
  List<CommissionPayment> payments;

  @override
  Stream<DayStats> watchToday() => Stream.value(today);

  @override
  Stream<List<CommissionPayment>> watchPayments() => Stream.value(payments);
}
