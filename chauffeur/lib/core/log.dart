import 'package:flutter/foundation.dart';

/// Journal d'erreurs : visible dans « adb logcat » / la console en debug.
/// Les écrans affichent un message clair en français ; la vraie cause est ici.
void logError(String where, Object error, [StackTrace? stack]) {
  debugPrint('[yando] $where : $error');
  if (stack != null && kDebugMode) debugPrint('$stack');
}
