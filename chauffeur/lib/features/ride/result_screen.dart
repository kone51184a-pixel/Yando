import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/scroll_fill.dart';
import '../../data/ride_models.dart';
import 'completion.dart';

/// Fin de course : **montant à encaisser** (`totalToCollect`, du serveur),
/// détail et gain du chauffeur. Écran sans maquette.
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key, required this.result});
  final CompleteResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: ScrollFill(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            40,
            AppDimens.pagePadding,
            20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: AppColors.chip,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 38,
                    color: AppColors.orange,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                S.rideDone,
                textAlign: TextAlign.center,
                style: AppText.titleMedium,
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(AppDimens.radiusCard),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      S.collectTitle,
                      style: AppText.eyebrow.copyWith(
                        color: AppColors.onNavyMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatFcfa(result.totalToCollect),
                      style: AppText.title.copyWith(
                        color: Colors.white,
                        fontSize: 32,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      S.collectHint,
                      style: AppText.small.copyWith(
                        color: AppColors.onNavyMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _Line(label: S.ridePrice, value: formatFcfa(result.price)),
              if (result.feesDue > 0) ...[
                const SizedBox(height: 8),
                _Line(
                  label: S.pendingFeesLine,
                  value: formatFcfa(result.feesDue),
                ),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: AppColors.border),
              ),
              _Line(
                label: S.yourEarnings,
                value: formatFcfa(result.driverEarnings),
                bold: true,
              ),
              const Spacer(),
              const SizedBox(height: 24),
              PrimaryButton(
                label: S.backToHome,
                onPressed: () =>
                    ref.read(completionProvider.notifier).dismiss(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: bold ? AppText.heading : AppText.body),
        ),
        Text(
          value,
          style: AppText.label.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: bold ? 16 : 13,
          ),
        ),
      ],
    );
  }
}
