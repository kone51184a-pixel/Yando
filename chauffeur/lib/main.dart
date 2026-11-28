import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/data_mode.dart';
import 'data/firebase/firebase_setup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!useFakeData) await initFirebase();
  // Manrope est embarquée (assets/fonts) : jamais de téléchargement, marche hors ligne.
  GoogleFonts.config.allowRuntimeFetching = false;
  runApp(const ProviderScope(child: YandoChauffeurApp()));
}
