import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/strings.dart';
import 'package:yando_passager/data/models.dart';

import 'helpers/pump.dart';

void main() {
  test('UserProfile : nom court, initiales, numéro masqué', () {
    const p = UserProfile(name: 'Mariam Traoré', phone: '70001234');
    expect(p.shortName, 'Mariam T.');
    expect(p.initials, 'MT');
    expect(p.maskedPhone, '+223 •• •• 12 34');
  });

  testWidgets('Profil : contenu de la maquette, sans mentions de démo', (
    tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(S.tabProfile));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Mariam T.'), findsOneWidget);
    expect(find.text('MT'), findsOneWidget);
    expect(find.text(S.edit), findsOneWidget);
    expect(find.text(S.information), findsOneWidget);
    expect(find.text(S.phone), findsOneWidget);
    expect(find.text(S.language), findsOneWidget);
    expect(find.text(S.history), findsOneWidget);
    expect(find.text('7 courses'), findsOneWidget);
    expect(find.text(S.settings), findsOneWidget);
    expect(find.text(S.notifications), findsOneWidget);
    expect(find.text(S.security), findsOneWidget);
    expect(find.text(S.logout), findsOneWidget);
    expect(find.textContaining('PROTOTYPE'), findsNothing);
    expect(find.textContaining('Simulation'), findsNothing);
    expect(find.textContaining('démonstration'), findsNothing);
  });

  testWidgets('Profil : « Se déconnecter » ramène à l\'intro', (tester) async {
    await pumpApp(tester, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(S.tabProfile));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(S.logout));
    await tester.tap(find.text(S.logout));
    await tester.pumpAndSettle();
    expect(find.text(S.accessDemo), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('Profil : « Modifier » change le nom', (tester) async {
    await pumpApp(tester, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(S.tabProfile));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.edit));
    await tester.pumpAndSettle();
    expect(find.text(S.editNameTitle), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Awa Diallo');
    await tester.tap(find.text(S.save));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text(S.editNameTitle), findsNothing);
    expect(find.text('Awa D.'), findsOneWidget);
    expect(find.text('AD'), findsOneWidget);
  });

  testWidgets('Profil : nom vide refusé, 80 caractères max', (tester) async {
    await pumpApp(tester, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(S.tabProfile));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.edit));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text(S.save));
    await tester.pump();
    expect(find.text(S.nameRequired), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'a' * 120);
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text.length, S.nameMaxLength);
  });
}
