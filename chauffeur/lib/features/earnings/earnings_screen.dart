import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/back_button_square.dart';
import '../../data/providers.dart';
import '../../data/ride_models.dart';

/// « Mes gains » : gains du jour, commission à reverser, versements reçus.
/// Écran sans maquette.
class EarningsScreen extends ConsumerWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayStatsProvider);
    final payments = ref.watch(paymentsProvider);
    final due = ref.watch(driverAccountProvider).value?.commissionDue ?? 0;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            16,
            AppDimens.pagePadding,
            24,
          ),
          children: [
            Row(
              children: [
                const BackButtonSquare(),
                const SizedBox(width: 14),
                Expanded(child: Text(S.myEarnings, style: AppText.titleMedium)),
              ],
            ),
            const SizedBox(height: 20),
            AsyncView<DayStats>(
              value: today,
              onRetry: () => ref.invalidate(todayStatsProvider),
              builder: (s) => _TodayCard(stats: s),
            ),
            const SizedBox(height: 18),
            _CommissionCard(due: due),
            const SizedBox(height: 22),
            Text(S.paymentsTitle, style: AppText.eyebrowMuted),
            const SizedBox(height: 8),
            AsyncView<List<CommissionPayment>>(
              value: payments,
              onRetry: () => ref.invalidate(paymentsProvider),
              builder: (list) => list.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(S.paymentsNone, style: AppText.body),
                    )
                  : Column(
                      children: [for (final p in list) _PaymentRow(payment: p)],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.stats});
  final DayStats stats;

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
            S.todayLabel,
            style: AppText.eyebrow.copyWith(color: AppColors.onNavyMuted),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  formatFcfa(stats.earnings),
                  style: AppText.title.copyWith(
                    color: Colors.white,
                    fontSize: 28,
                  ),
                ),
              ),
              Text(
                S.ridesCount(stats.rides),
                style: AppText.label.copyWith(color: AppColors.onNavyMuted),
              ),
            ],
          ),
          if (stats.tips > 0) ...[
            const SizedBox(height: 8),
            Text(
              '${S.tipsLine} : ${formatFcfa(stats.tips)}',
              style: AppText.small.copyWith(color: AppColors.onNavyMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _CommissionCard extends StatelessWidget {
  const _CommissionCard({required this.due});
  final int due;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.commissionTitle, style: AppText.eyebrow),
          const SizedBox(height: 8),
          Text(
            due > 0 ? formatFcfa(due) : S.commissionNone,
            style: due > 0
                ? AppText.title.copyWith(fontSize: 26)
                : AppText.heading,
          ),
          if (due > 0) ...[
            const SizedBox(height: 6),
            Text(S.commissionHint, style: AppText.small),
          ],
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.payment});
  final CommissionPayment payment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.chip,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.payments_outlined,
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
                  formatRideDate(payment.createdAt),
                  style: AppText.heading.copyWith(fontSize: 14),
                ),
                if (payment.balanceAfter != null)
                  Text(
                    S.balanceAfter(formatFcfa(payment.balanceAfter!)),
                    style: AppText.small,
                  ),
              ],
            ),
          ),
          Text(
            formatFcfa(payment.amount),
            style: AppText.label.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
