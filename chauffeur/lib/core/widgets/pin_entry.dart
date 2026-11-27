import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';

/// Saisie d'un code à [length] chiffres : cases arrondies, clavier numérique.
class PinEntry extends StatelessWidget {
  const PinEntry({
    super.key,
    required this.controller,
    required this.onChanged,
    this.length = 4,
    this.focusNode,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final int length;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Champ réel invisible : clavier, collage, suppression.
        Opacity(
          opacity: 0,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(length),
            ],
            onChanged: onChanged,
          ),
        ),
        IgnorePointer(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Container(
                    width: 52,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(
                        AppDimens.radiusField,
                      ),
                      border: Border.all(
                        color: i < controller.text.length
                            ? AppColors.navy
                            : AppColors.border,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      i < controller.text.length ? controller.text[i] : '',
                      style: AppText.title,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
