import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/theme.dart';

/// Bouton retour : carré blanc arrondi à contour fin, flèche bleu marine.
class BackButtonSquare extends StatelessWidget {
  const BackButtonSquare({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.pop(),
        child: const SizedBox(
          width: 34,
          height: 34,
          child: Icon(Icons.arrow_back, size: 16, color: AppColors.navy),
        ),
      ),
    );
  }
}
