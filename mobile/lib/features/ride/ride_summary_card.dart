import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../data/ride_models.dart';

/// Résumé de la course : trajet, gamme, prix (montants du serveur).
class RideSummaryCard extends StatelessWidget {
  const RideSummaryCard({super.key, required this.ride});
  final LiveRide ride;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimens.radiusField),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.navy, width: 2.5),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  ride.pickup.label,
                  style: AppText.heading.copyWith(fontSize: 14),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 5, top: 4, bottom: 4),
            child: Container(width: 1.5, height: 14, color: AppColors.border),
          ),
          Row(
            children: [
              const Icon(
                Icons.place_outlined,
                size: 16,
                color: AppColors.orange,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  ride.dropoff.label,
                  style: AppText.heading.copyWith(fontSize: 14),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.border),
          ),
          _Line(label: ride.category.label, value: formatFcfa(ride.price)),
          if (ride.feesDue > 0) ...[
            const SizedBox(height: 6),
            _Line(
              label: S.pendingFeesShort,
              value: formatFcfa(ride.feesDue),
              muted: true,
            ),
          ],
          const SizedBox(height: 6),
          Text('${S.cash} • ${S.cashHint}', style: AppText.small),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.muted = false});
  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: muted ? AppText.labelMuted : AppText.label),
        ),
        Text(value, style: AppText.label.copyWith(fontWeight: FontWeight.w800)),
      ],
    );
  }
}
