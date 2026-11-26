import 'package:flutter/foundation.dart' show kDebugMode;

import '../data/data_mode.dart';

/// `--dart-define=DEMO=true` : version de démonstration (ex. web de test).
const _demoFlag = bool.fromEnvironment('DEMO');

/// Boutons « Accéder à la démo » / « Continuer avec le compte démo ».
///
/// - en debug : toujours visibles ;
/// - en release : seulement avec `--dart-define=DEMO=true` ET données fictives
///   (le bouton démo n'a aucun sens avec le vrai Firebase).
/// Une release normale (sans DEMO) ne les contient jamais.
const showDemoButtons = kDebugMode || (_demoFlag && useFakeData);
