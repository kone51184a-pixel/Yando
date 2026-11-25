import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/format.dart';
import 'package:yando_passager/core/strings.dart';

import 'helpers/pump.dart';

void main() {
  test('formatFcfa : espaces entre les milliers', () {
    expect(formatFcfa(12450), '12 450 FCFA');
    expect(formatFcfa(850), '850 FCFA');
  });

  test('formatRideDate : aujourd\'hui ou jour + mois', () {
    final now = DateTime(2026, 11, 25, 12);
    expect(
      formatRideDate(DateTime(2026, 11, 25, 9, 42), now: now),
      "Aujourd'hui, 09:42",
    );
    expect(
      formatRideDate(DateTime(2026, 6, 12, 17, 20), now: now),
      '12 juin, 17:20',
    );
  });

  testWidgets('Mes courses : résumé du mois et historique', (tester) async {
    await pumpApp(tester, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(S.tabRides));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text(S.thisMonth), findsOneWidget);
    expect(find.text('7 courses'), findsOneWidget);
    expect(find.text(formatFcfa(12450)), findsOneWidget);
    expect(find.text(S.history), findsOneWidget);
    expect(find.text('ACI 2000 → Badalabougou'), findsOneWidget);
    expect(find.text(formatFcfa(1850)), findsOneWidget);
    expect(find.text(S.statusCompleted), findsNWidgets(2));
    expect(find.text(S.statusCancelled), findsOneWidget);
    expect(find.textContaining('PROTOTYPE'), findsNothing);
    expect(find.textContaining('état vide'), findsNothing);
  });

  testWidgets('Détail : feuille du bas avec catégorie, trajet, montant', (
    tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(S.tabRides));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ACI 2000 → Badalabougou'));
    await tester.pumpAndSettle();

    expect(find.text(S.rideDetail), findsOneWidget);
    expect(find.text(S.category), findsOneWidget);
    expect(find.text('Standard'), findsWidgets);
    expect(find.text('ACI 2000'), findsOneWidget);
    expect(find.text(S.to), findsOneWidget);
    expect(find.text('Badalabougou'), findsOneWidget);
    expect(find.text(S.amount), findsOneWidget);
    expect(find.text(S.viewReceipt), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text(S.rideDetail), findsNothing);
  });
}
