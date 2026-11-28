import 'package:firebase_messaging/firebase_messaging.dart';

import '../../core/log.dart';
import '../push_service.dart';

class FirebasePushService implements PushService {
  FirebasePushService({FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  @override
  Future<String?> start() async {
    try {
      // Android 13+ : autorisation POST_NOTIFICATIONS. Un refus n'empêche pas
      // de travailler : les offres arrivent par Firestore.
      final settings = await _messaging.requestPermission().timeout(
        const Duration(seconds: 20),
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return null;
      }
      // TODO: à vérifier sur appareil réel (token reçu, notification livrée).
      // getToken est déprécié, mais le backend envoie vers un token FCM classique.
      // ignore: deprecated_member_use
      return await _messaging.getToken().timeout(const Duration(seconds: 10));
    } catch (e, s) {
      logError('push: token indisponible', e, s);
      return null;
    }
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenChanges => _messaging.onTokenRefresh;
}
