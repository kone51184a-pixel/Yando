import 'dart:async';

/// Notifications push (FCM) : le chauffeur est prévenu d'une offre même si
/// l'app est en arrière-plan. **Ce n'est qu'un plus** : les offres restent lues
/// dans Firestore (docs/API.md §3), l'app marche sans la notification.
abstract interface class PushService {
  /// Demande l'autorisation d'afficher les notifications (Android 13+) puis
  /// renvoie le token FCM. `null` si refusé, indisponible ou trop lent : on ne
  /// bloque jamais l'app pour une notification.
  Future<String?> start();

  /// Nouveau token (FCM le renouvelle de temps en temps).
  Stream<String> get tokenChanges;
}

/// Démonstration et tests : aucune notification.
class FakePushService implements PushService {
  FakePushService({this.token = 'fake-fcm-token'});

  final String? token;
  final _controller = StreamController<String>.broadcast();
  int startCount = 0;

  @override
  Future<String?> start() async {
    startCount++;
    return token;
  }

  @override
  Stream<String> get tokenChanges => _controller.stream;

  /// Pour les tests : simule un renouvellement de token.
  void refresh(String t) => _controller.add(t);
}
