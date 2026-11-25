import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';

/// Aperçu de carte de l'accueil (dessiné, comme la maquette).
/// À remplacer par une vraie carte quand le fournisseur de carte sera choisi.
class MapPreview extends StatelessWidget {
  const MapPreview({super.key, this.height = 215, this.onRecenter});
  final double height;
  final VoidCallback? onRecenter;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _MapPainter())),
          const Positioned(left: 22, top: 40, child: _MapLabel(0)),
          const Positioned(right: -6, top: 28, child: _MapLabel(1)),
          const Positioned(left: 110, bottom: 36, child: _MapLabel(2)),
          const Positioned(left: 6, top: 38, child: _StartPin()),
          const Positioned(right: 8, top: 122, child: _EndPin()),
          Positioned(
            right: 14,
            top: 14,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              elevation: 2,
              shadowColor: AppColors.shadowNavy,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onRecenter,
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    Icons.near_me_outlined,
                    size: 18,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapLabel extends StatelessWidget {
  const _MapLabel(this.index);
  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.mapLabelBg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        S.mapLabels[index],
        style: AppText.small.copyWith(fontSize: 9),
      ),
    );
  }
}

class _StartPin extends StatelessWidget {
  const _StartPin();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: AppColors.navy,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x33003366), blurRadius: 6)],
      ),
      child: Center(
        child: Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

class _EndPin extends StatelessWidget {
  const _EndPin();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: AppColors.orange,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x33FF6B00), blurRadius: 6)],
      ),
      child: const Icon(Icons.place_outlined, size: 14, color: Colors.white),
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.mapLand);

    // Routes
    final road = Paint()
      ..color = AppColors.mapRoad
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    road.strokeWidth = 9;
    canvas.drawLine(Offset(w * 0.45, 0), Offset(w * 0.62, h * 0.85), road);
    canvas.drawLine(Offset(w * 0.62, 0), Offset(w * 0.85, h * 0.8), road);
    road.strokeWidth = 5;
    canvas.drawLine(Offset(w * 0.2, 0), Offset(w * 0.34, h * 0.8), road);
    road.strokeWidth = 3;
    canvas.drawLine(Offset(0, h * 0.5), Offset(w, h * 0.4), road);
    canvas.drawLine(Offset(w * 0.05, h * 0.25), Offset(w * 0.5, h * 0.6), road);

    // Fleuve
    final water = Path()
      ..moveTo(0, h * 0.84)
      ..cubicTo(w * 0.3, h * 0.8, w * 0.7, h * 0.86, w, h * 0.74)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(water, Paint()..color = AppColors.water);

    // Itinéraire en pointillé orange
    final route = Path()
      ..moveTo(w * 0.1, h * 0.33)
      ..cubicTo(w * 0.28, h * 0.3, w * 0.3, h * 0.65, w * 0.5, h * 0.64)
      ..cubicTo(w * 0.65, h * 0.63, w * 0.75, h * 0.78, w * 0.88, h * 0.72);
    final dash = Paint()
      ..color = AppColors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.butt;
    for (final m in route.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 5), dash);
        d += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
