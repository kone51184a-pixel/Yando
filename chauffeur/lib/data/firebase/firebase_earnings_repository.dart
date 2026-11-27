import 'package:cloud_firestore/cloud_firestore.dart' hide GeoPoint;
import 'package:firebase_auth/firebase_auth.dart';

import '../earnings_repository.dart';
import '../ride_models.dart';

int _int(Object? v) => v is num ? v.round() : 0;

class FirebaseEarningsRepository implements EarningsRepository {
  FirebaseEarningsRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Utilisateur non connecté.');
    return uid;
  }

  @override
  Stream<DayStats> watchToday() {
    // Le serveur range les gains par jour UTC (= jour de Bamako).
    final day = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    return _db.doc('drivers/$_uid/dailyStats/$day').snapshots().map((s) {
      final d = s.data();
      return DayStats(
        rides: _int(d?['rides']),
        earnings: _int(d?['earnings']),
        tips: _int(d?['tips']),
      );
    });
  }

  @override
  Stream<List<CommissionPayment>> watchPayments() => _db
      .collection('commissionPayments')
      .where('driverId', isEqualTo: _uid)
      .snapshots()
      .map((q) {
        final list = <CommissionPayment>[];
        for (final doc in q.docs) {
          final d = doc.data();
          final at = d['createdAt'];
          if (at is! Timestamp) continue;
          list.add(
            CommissionPayment(
              amount: _int(d['amount']),
              createdAt: at.toDate(),
              balanceAfter: d['balanceAfter'] is num
                  ? _int(d['balanceAfter'])
                  : null,
            ),
          );
        }
        // Tri côté app : pas d'index à créer pour un seul filtre.
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list.take(10).toList();
      });
}
