import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../log.dart';
import '../strings.dart';
import '../theme/theme.dart';

/// Affiche chargement / erreur claire avec « Réessayer » / données.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.onRetry,
    required this.builder,
    this.loadingLabel,
  });
  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  /// Texte sous la roue de chargement (facultatif).
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: builder,
      loading: () => Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.orange),
              if (loadingLabel != null) ...[
                const SizedBox(height: 14),
                Text(loadingLabel!, style: AppText.labelMuted),
              ],
            ],
          ),
        ),
      ),
      error: (e, st) {
        logError('AsyncView', e, st);
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                S.errorNetwork,
                textAlign: TextAlign.center,
                style: AppText.body,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: onRetry,
                child: Text(
                  S.retry,
                  style: AppText.label.copyWith(color: AppColors.orange),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
