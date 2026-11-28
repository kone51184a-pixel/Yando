import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../data_mode.dart';
import 'package:cloud_functions/cloud_functions.dart';

/// Région des fonctions (voir docs/API.md).
const functionsRegion = 'europe-west1';

final FirebaseFunctions functions = FirebaseFunctions.instanceFor(
  region: functionsRegion,
);

/// Base temps réel du projet `yando-express`, région europe-west1 : l'adresse
/// n'est pas celle par défaut, il faut donc la donner explicitement.
const realtimeDatabaseUrl =
    'https://yando-express-default-rtdb.europe-west1.firebasedatabase.app';

/// Base temps réel à utiliser partout (positions des chauffeurs). Les
/// émulateurs gardent l'instance par défaut (adresse fixée dans firebase_setup.dart).
FirebaseDatabase get realtimeDb => useFirebaseEmulator
    ? FirebaseDatabase.instance
    : FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL: realtimeDatabaseUrl,
      );
