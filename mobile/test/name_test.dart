import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/core/widgets/back_button_square.dart';
import 'package:yando_passager/core/widgets/buttons.dart';
import 'package:yando_passager/data/models.dart';
import 'package:yando_passager/data/providers.dart';
import 'package:yando_passager/data/repositories.dart';

import 'helpers/pump.dart';

/// Profil d'un nouveau passager : nom provisoire tant qu'il n'a pas saisi le sien.
class _NewUser implements ProfileRepository {
  String name = defaultPassengerName;
  bool fail = false;

  /// Faux tant que le profil n'est pas créé (le serveur le crée juste après la connexion).
  bool exists = true;
  final _changes = StreamController<UserProfile>.broadcast();
  UserProfile get _profile => UserProfile(name: name, phone: '70000000');

  @override
  Future<UserProfile> getProfile() async => _profile;

  @override
  Stream<UserProfile> watchProfile() => Stream<UserProfile>.multi((sink) {
    if (exists) sink.add(_profile);
    final sub = _changes.stream.listen(sink.add);
    sink.onCancel = sub.cancel;
  });

  /// Simule la création tardive du profil.
  void create() {
    exists = true;
    _changes.add(_profile);
  }

  @override
  Future<void> updateName(String n) async {
    if (fail) throw Exception('réseau');
    name = n;
    _changes.add(_profile);
  }
}

PrimaryButton _button(WidgetTester t) =>
    t.widget<PrimaryButton>(find.byType(PrimaryButton));

Future<_NewUser> _open(WidgetTester tester, {bool fail = false}) async {
  final repo = _NewUser()..fail = fail;
  await pumpApp(
    tester,
    signedIn: true,
    overrides: [profileRepositoryProvider.overrideWithValue(repo)],
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('Première connexion : « Votre nom » s\'affiche, sans retour', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text(S.yourNameSubtitle), findsOneWidget);
    expect(find.text(S.yourNameSubtitle), findsOneWidget);
    expect(find.byType(BackButtonSquare), findsNothing);
    expect(_button(tester).onPressed, isNull);
  });

  testWidgets('Un nom vide ou des espaces ne suffisent pas', (tester) async {
    await _open(tester);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(_button(tester).onPressed, isNull);
  });

  testWidgets('Saisir son nom mène à l\'accueil avec le prénom', (
    tester,
  ) async {
    final repo = await _open(tester);
    await tester.enterText(find.byType(TextField), 'Awa Diallo');
    await tester.pump();
    expect(_button(tester).onPressed, isNotNull);

    await tester.tap(find.text(S.continueLabel));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(repo.name, 'Awa Diallo');
    expect(find.text(S.yourNameSubtitle), findsNothing);
    expect(find.text(S.newTrip), findsOneWidget); // accueil
    expect(find.text('Awa'), findsOneWidget);
  });

  testWidgets('Échec réseau : message, on reste sur « Votre nom »', (
    tester,
  ) async {
    await _open(tester, fail: true);
    await tester.enterText(find.byType(TextField), 'Awa');
    await tester.pump();
    await tester.tap(find.text(S.continueLabel));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text(S.errorNetwork), findsOneWidget);
    expect(find.text(S.yourNameSubtitle), findsOneWidget);
  });

  testWidgets('Un passager qui a déjà un nom ne revoit pas l\'écran', (
    tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(S.yourNameSubtitle), findsNothing);
    expect(find.text(S.newTrip), findsOneWidget);
  });

  testWidgets('Profil créé juste après la connexion : « Votre nom » apparaît', (
    tester,
  ) async {
    // Régression trouvée sur émulateur : l'accueil s'ouvre avant que le profil
    // existe ; il ne doit pas rester bloqué sans prénom.
    final repo = _NewUser()..exists = false;
    await pumpApp(
      tester,
      signedIn: true,
      overrides: [profileRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(S.yourNameSubtitle), findsNothing);
    expect(find.text(S.newTrip), findsOneWidget);

    repo.create();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(S.yourNameSubtitle), findsOneWidget);
  });
}
