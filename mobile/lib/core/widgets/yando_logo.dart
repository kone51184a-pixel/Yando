import 'package:flutter/material.dart';

import '../strings.dart';
import '../theme/theme.dart';

/// Carré orange arrondi avec un « Y » blanc.
class YandoMark extends StatelessWidget {
  const YandoMark({super.key, this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.orange,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Text(
        'Y',
        style: AppText.button.copyWith(fontSize: size * 0.5),
      ),
    );
  }
}

/// Logo complet : carré + « YANDO » + « EXPRESS ».
/// [onDark] : « YANDO » en blanc sur fond bleu.
class YandoLogo extends StatelessWidget {
  const YandoLogo({super.key, this.onDark = false});
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final base = AppText.label.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.2,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const YandoMark(),
        const SizedBox(width: 10),
        Text(S.appNameYando,
            style: base.copyWith(color: onDark ? Colors.white : AppColors.navy)),
        const SizedBox(width: 3),
        Text(S.appNameExpress, style: base.copyWith(color: AppColors.orange)),
      ],
    );
  }
}
