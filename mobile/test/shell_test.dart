import 'package:flutter_test/flutter_test.dart';
import 'package:yando_passager/core/strings.dart';

import 'helpers/pump.dart';

void main() {
  testWidgets('la barre d\'onglets propose Accueil / Courses / Profil', (
    tester,
  ) async {
    await pumpApp(tester, signedIn: true);
    await tester.pumpAndSettle();
    expect(find.text(S.tabHome), findsOneWidget);
    expect(find.text(S.tabRides), findsOneWidget);
    expect(find.text(S.tabProfile), findsOneWidget);
    await tester.tap(find.text(S.tabRides));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.tabProfile));
    await tester.pumpAndSettle();
  });
}
