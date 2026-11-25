import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/yando_logo.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'ride_detail_sheet.dart';

class RidesScreen extends ConsumerWidget {
  const RidesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(monthSummaryProvider);
    final rides = ref.watch(ridesProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.orange,
          onRefresh: () async {
            ref.invalidate(monthSummaryProvider);
            ref.invalidate(ridesProvider);
            await ref.read(ridesProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.pagePadding,
              10,
              AppDimens.pagePadding,
              24,
            ),
            children: [
              Row(
                children: [
                  const YandoMark(size: 26),
                  const SizedBox(width: 12),
                  Text(S.myRides, style: AppText.heading),
                ],
              ),
              const SizedBox(height: 16),
              AsyncView<MonthSummary>(
                value: summary,
                onRetry: () => ref.invalidate(monthSummaryProvider),
                builder: (s) => _SummaryCard(summary: s),
              ),
              const SizedBox(height: 22),
              Text(S.history, style: AppText.heading),
              const SizedBox(height: 12),
              AsyncView<List<Ride>>(
                value: rides,
                onRetry: () => ref.invalidate(ridesProvider),
                builder: (list) => list.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(S.noRides, style: AppText.body),
                        ),
                      )
                    : Column(
                        children: [
                          for (final r in list) ...[
                            RideCard(
                              ride: r,
                              onTap: () => showRideDetail(context, r),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});
  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.thisMonth,
            style: AppText.eyebrow.copyWith(color: AppColors.onNavyMuted),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  S.ridesCount(summary.count),
                  style: AppText.title.copyWith(
                    color: Colors.white,
                    fontSize: 28,
                  ),
                ),
              ),
              Text(
                formatFcfa(summary.total),
                style: AppText.label.copyWith(color: AppColors.onNavyMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Ligne de l'historique.
class RideCard extends StatelessWidget {
  const RideCard({super.key, required this.ride, required this.onTap});
  final Ride ride;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = ride.status == RideStatus.completed;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.chip,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  ride.category == RideCategory.motoExpress
                      ? Icons.near_me_outlined
                      : Icons.directions_car_outlined,
                  size: 18,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${ride.pickup} → ${ride.dropoff}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.heading.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 3),
                    Text.rich(
                      TextSpan(
                        style: AppText.labelMuted,
                        children: [
                          TextSpan(
                            text: '${formatRideDate(ride.createdAt)} • ',
                          ),
                          TextSpan(
                            text: ride.category.label,
                            style: ride.category == RideCategory.comfort
                                ? const TextStyle(color: AppColors.accentBlue)
                                : null,
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      done ? S.statusCompleted : S.statusCancelled,
                      style: AppText.small.copyWith(
                        fontWeight: FontWeight.w700,
                        color: done ? AppColors.success : AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatFcfa(ride.amount),
                    style: AppText.label.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
