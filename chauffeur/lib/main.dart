import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/data_mode.dart';
import 'data/firebase/firebase_setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!useFakeData) await initFirebase();
  runApp(const ProviderScope(child: YandoChauffeurApp()));
}
