import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Bouton orange plein. [onPressed] null = désactivé (orange ~30 %).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return SizedBox(
      width: double.infinity,
      height: AppDimens.buttonHeight,
      child: Material(
        color: enabled ? AppColors.orange : AppColors.orangeDisabled,
        borderRadius: BorderRadius.circular(AppDimens.radiusButton),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radiusButton),
          onTap: enabled ? onPressed : null,
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Text(label, style: AppText.button),
          ),
        ),
      ),
    );
  }
}

/// Bouton à contour, texte bleu marine. [onDark] : version sur fond bleu.
class OutlineButtonX extends StatelessWidget {
  const OutlineButtonX({
    super.key,
    required this.label,
    required this.onPressed,
    this.onDark = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppDimens.buttonHeight,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: onDark ? Colors.transparent : AppColors.surface,
          side: BorderSide(
            color: onDark ? AppColors.onNavyFaint : AppColors.border,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.radiusButton),
          ),
        ),
        child: Text(label, style: onDark ? AppText.button : AppText.buttonDark),
      ),
    );
  }
}
