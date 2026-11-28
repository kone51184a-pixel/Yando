import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:yando_chauffeur/core/theme/theme.dart';

void main() {
  testWidgets('Manrope vient des assets, sans téléchargement', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await tester.pumpWidget(
      MaterialApp(home: Text('Yando', style: AppText.button)),
    );
    await GoogleFonts.pendingFonts();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
