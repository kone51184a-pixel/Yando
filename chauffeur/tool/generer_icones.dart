// Génère assets/icon/*.png (logo de la maquette : carré orange arrondi + « Y » blanc).
// Lancer : flutter test tool/generer_icones.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _orange = Color(0xFFFF6B00);

Future<void> _png(String path, void Function(Canvas c, double s) draw) async {
  const s = 1024.0;
  final rec = ui.PictureRecorder();
  draw(Canvas(rec), s);
  final img = await rec.endRecording().toImage(s.toInt(), s.toInt());
  final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
  File(path).writeAsBytesSync(bytes.buffer.asUint8List());
}

void _y(Canvas c, double s, double fontSize) {
  final tp = TextPainter(
    text: TextSpan(
      text: 'Y',
      style: TextStyle(
        fontFamily: 'Manrope',
        fontWeight: FontWeight.w800,
        fontSize: fontSize,
        color: Colors.white,
        height: 1,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, Offset((s - tp.width) / 2, (s - tp.height) / 2));
}

void main() {
  test('génère les icônes', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loader = FontLoader('Manrope');
    for (final f in ['ExtraBold']) {
      final b = File('assets/fonts/Manrope-$f.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(b)));
    }
    await loader.load();
    Directory('assets/icon').createSync(recursive: true);
    // Icône complète (carré arrondi, même proportion que YandoMark : rayon 30 %).
    await _png('assets/icon/icon.png', (c, s) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, s, s),
          Radius.circular(s * 0.3),
        ),
        Paint()..color = _orange,
      );
      _y(c, s, s * 0.62);
    });
    // Premier plan adaptatif : « Y » seul, dans la zone sûre (66 %).
    await _png('assets/icon/icon_foreground.png', (c, s) => _y(c, s, s * 0.46));
    // Icône de notification (barre d'état) : silhouette du « Y », une taille par densité.
    const densities = {
      'mdpi': 24,
      'hdpi': 36,
      'xhdpi': 48,
      'xxhdpi': 72,
      'xxxhdpi': 96,
    };
    for (final e in densities.entries) {
      final px = e.value.toDouble();
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      _y(c, px, px * 0.95);
      final img = await rec.endRecording().toImage(e.value, e.value);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
      final dir = Directory('android/app/src/main/res/drawable-${e.key}')
        ..createSync(recursive: true);
      File(
        '${dir.path}/ic_stat_yando.png',
      ).writeAsBytesSync(bytes.buffer.asUint8List());
    }
  });
}
