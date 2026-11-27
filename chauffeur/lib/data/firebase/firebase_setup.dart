import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../data_mode.dart';
import 'firebase_instances.dart';

/// À appeler une fois au démarrage quand `useFakeData` est faux.
Future<void> initFirebase() async {
  if (useFirebaseEmulator) {
    // Projet de développement des émulateurs (voir docs/API.md et firebase.json).
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        // Clé fictive, mais au bon format (AIza + 35 caractères) : le SDK Android la
        // vérifie avant de parler aux émulateurs.
        apiKey: 'AIzaSyDemoDemoDemoDemoDemoDemoDemoDemo0',
        appId: '1:000000000000:android:0000000000000000',
        messagingSenderId: '000000000000',
        projectId: 'demo-vtc-bamako',
        databaseURL: 'https://demo-vtc-bamako-default-rtdb.firebaseio.com',
        storageBucket: 'demo-vtc-bamako.appspot.com',
      ),
    );
    const host = '10.0.2.2'; // le PC vu depuis l'émulateur Android
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8085);
    FirebaseDatabase.instance.useDatabaseEmulator(host, 9000);
    await FirebaseStorage.instance.useStorageEmulator(host, 9199);
    functions.useFunctionsEmulator(host, 5001);
  } else {
    // Utilise google-services.json (à ajouter quand le projet Firebase existera).
    await Firebase.initializeApp();
  }
}
