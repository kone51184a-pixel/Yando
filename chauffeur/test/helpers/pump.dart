import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yando_chauffeur/app.dart';
import 'package:yando_chauffeur/data/fake_auth_repository.dart';
import 'package:yando_chauffeur/core/map/map_provider.dart';
import 'package:yando_chauffeur/data/providers.dart';
import 'fake_map.dart';

/// Lance l'app chauffeur avec des données fictives (sans réseau pour les polices).
Future<FakeAuthRepository> pumpApp(
  WidgetTester tester, {
  bool signedIn = false,
  FakeAuthRepository? authRepo,
  FakeMapProvider? map,
  List<Override> overrides = const [],
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  tester.view.physicalSize = const Size(1080, 2200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final auth = authRepo ?? FakeAuthRepository();
  if (signedIn) await tester.runAsync(() => auth.verifyCode('000000'));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        mapProviderProvider.overrideWithValue(map ?? FakeMapProvider()),
        ...overrides,
      ],
      child: const YandoChauffeurApp(),
    ),
  );
  await tester.pump();
  return auth;
}
