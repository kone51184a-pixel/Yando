import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_chauffeur/core/strings.dart';
import 'package:yando_chauffeur/core/widgets/buttons.dart';
import 'package:yando_chauffeur/data/fake_driver_repository.dart';
import 'package:yando_chauffeur/data/models.dart';
import 'package:yando_chauffeur/data/providers.dart';

import 'helpers/pump.dart';

class _Recording extends FakeDriverRepository {
  int claims = 0;
  @override
  Future<void> refreshClaims() async => claims++;
}

PrimaryButton _send(WidgetTester t) =>
    t.widget<PrimaryButton>(find.byType(PrimaryButton));

/// Ouvre l'app connectée ; écran très haut pour que tout le formulaire existe.
Future<void> _open(WidgetTester tester, FakeDriverRepository repo) async {
  await pumpApp(
    tester,
    signedIn: true,
    overrides: [
      driverRepositoryProvider.overrideWithValue(repo),
      photoPickerProvider.overrideWithValue(FakePhotoPicker()),
    ],
  );
  tester.view.physicalSize = const Size(1080, 7000);
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester) async {
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), 'Moussa Traoré');
  await tester.enterText(fields.at(1), 'Jakarta 125');
  await tester.enterText(fields.at(2), 'Rouge');
  await tester.enterText(fields.at(3), 'ab-1234-md');
  await tester.pump();
}

void main() {
  testWidgets('Inscription : le bouton attend les champs et les 3 documents', (
    tester,
  ) async {
    await _open(tester, FakeDriverRepository());
    expect(find.text(S.registerEyebrow), findsOneWidget);
    expect(_send(tester).onPressed, isNull);

    await _fill(tester);
    expect(_send(tester).onPressed, isNull); // documents manquants

    await tester.tap(find.text(S.docLicense));
    await tester.tap(find.text(S.docIdCard));
    await tester.pump();
    expect(_send(tester).onPressed, isNull);
    await tester.tap(find.text(S.docVehicle));
    await tester.pump();
    // La photo de profil est facultative.
    expect(find.text(S.docOptional), findsOneWidget);
    expect(_send(tester).onPressed, isNotNull);
  });

  testWidgets('Inscription : envoi puis écran d\'attente', (tester) async {
    final repo = FakeDriverRepository();
    await _open(tester, repo);
    await _fill(tester);
    await tester.tap(find.text('Moto Express'));
    for (final l in [S.docLicense, S.docIdCard, S.docVehicle]) {
      await tester.tap(find.text(l));
    }
    await tester.pump();
    await tester.tap(find.text(S.sendFile));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    final r = repo.lastRegistration!;
    expect(r.name, 'Moussa Traoré');
    expect(r.vehicleClass, VehicleClass.moto);
    expect(r.plate, 'AB-1234-MD');
    expect(
      r.photos.keys,
      containsAll([DocKind.license, DocKind.idCard, DocKind.vehicleDocs]),
    );
    expect(find.text(S.pendingTitle), findsOneWidget);
  });

  testWidgets('Validation par l\'admin : on recharge les droits puis accueil', (
    tester,
  ) async {
    final repo = _Recording();
    await _open(tester, repo);
    repo.emit(const DriverAccount(status: DriverStatus.pending, name: 'M'));
    await tester.pump();
    await tester.pump();
    expect(find.text(S.pendingTitle), findsOneWidget);

    repo.emit(const DriverAccount(status: DriverStatus.approved, name: 'M'));
    await tester.pump();
    await tester.pump();
    expect(repo.claims, 1);
    expect(find.text(S.pendingTitle), findsNothing);
  });

  testWidgets('Dossier refusé : motif affiché', (tester) async {
    final repo = FakeDriverRepository();
    await _open(tester, repo);
    repo.emit(
      const DriverAccount(
        status: DriverStatus.rejected,
        name: 'M',
        reason: 'Permis illisible',
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(S.rejectedTitle), findsOneWidget);
    expect(find.text('Permis illisible'), findsOneWidget);
  });

  testWidgets('Compte suspendu : message dédié', (tester) async {
    final repo = FakeDriverRepository();
    await _open(tester, repo);
    repo.emit(const DriverAccount(status: DriverStatus.suspended, name: 'M'));
    await tester.pump();
    await tester.pump();
    expect(find.text(S.suspendedTitle), findsOneWidget);
  });
}
