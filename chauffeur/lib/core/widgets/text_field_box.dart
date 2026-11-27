import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';

/// Champ de saisie au style de l'app : titre, cadre arrondi, texte bleu marine.
class TextFieldBox extends StatelessWidget {
  const TextFieldBox({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.onChanged,
    this.maxLength,
    this.capitalization = TextCapitalization.words,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final int? maxLength;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.label),
        const SizedBox(height: 8),
        Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppDimens.radiusField),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textCapitalization: capitalization,
            inputFormatters: [
              if (maxLength != null)
                LengthLimitingTextInputFormatter(maxLength),
            ],
            style: AppText.label.copyWith(fontSize: 15),
            cursorColor: AppColors.orange,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppText.label.copyWith(
                fontSize: 15,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}
