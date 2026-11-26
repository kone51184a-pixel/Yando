import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yando_passager/app.dart';
import 'package:yando_passager/data/fake_repositories.dart';
import 'package:yando_passager/data/providers.dart';

/// Lance l'app complète avec des données fictives (sans réseau pour les polices).
Future<FakeAuthRepository> pumpApp(
  WidgetTester tester, {
  bool signedIn = false,
  FakeAuthRepository? authRepo,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.physicalSize = const Size(1080, 2200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final auth = authRepo ?? FakeAuthRepository();
  if (signedIn) await tester.runAsync(() => auth.verifyCode('0000'));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: const YandoApp(),
    ),
  );
  await tester.pump();
  return auth;
}
