import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../data/providers.dart';
import '../../data/ride_models.dart';
import 'cancel_sheet.dart';
import 'trip_map.dart';

/// Chauffeur en route / arrivé / course en cours : carte en direct, fiche du
/// chauffeur, code PIN, annulation (avant le départ seulement).
class TripView extends ConsumerWidget {
  const TripView({super.key, required this.ride});
  final LiveRide ride;

  String get _title => switch (ride.state) {
    RideState.driverAssigned => S.tripAssignedTitle,
    RideState.driverArrived => S.tripArrivedTitle,
    _ => S.tripInProgressTitle,
  };

  bool get _showPin =>
      ride.state == RideState.driverAssigned ||
      ride.state == RideState.driverArrived;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, box) => Column(
        children: [
          Expanded(child: TripMap(ride: ride)),
          Container(
            width: double.infinity,
            constraints: BoxConstraints(maxHeight: box.maxHeight * 0.62),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(color: AppColors.shadowSoft, blurRadius: 14),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.pagePadding,
                      22,
                      AppDimens.pagePadding,
                      8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_title, style: AppText.titleMedium),
                        if (ride.driver != null) ...[
                          const SizedBox(height: 16),
                          _DriverCard(driver: ride.driver!),
                        ],
                        if (_showPin) ...[
                          const SizedBox(height: 16),
                          _PinBox(rideId: ride.id),
                        ],
                        const SizedBox(height: 16),
                        _PriceRow(ride: ride),
                      ],
                    ),
                  ),
                ),
                // Annuler : toujours visible, avant le départ seulement.
                if (_showPin)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimens.pagePadding,
                      8,
                      AppDimens.pagePadding,
                      18,
                    ),
                    child: OutlineButtonX(
                      label: S.cancelRide,
                      onPressed: () => showCancelSheet(context, ride),
                    ),
                  )
                else
                  const SizedBox(height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  final first = parts.first[0];
  return (parts.length > 1 ? first + parts.last[0] : first).toUpperCase();
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({required this.driver});
  final DriverInfo driver;

  @override
  Widget build(BuildContext context) {
    final vehicle = [
      driver.vehicleModel,
      driver.vehicleColor,
    ].whereType<String>().join(' • ');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.navy,
              shape: BoxShape.circle,
            ),
            child: Text(
              _initials(driver.name),
              style: AppText.button.copyWith(fontSize: 15),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        driver.name,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.heading.copyWith(fontSize: 15),
                      ),
                    ),
                    if (driver.rating != null) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.star, size: 14, color: AppColors.orange),
                      const SizedBox(width: 2),
                      Text(
                        driver.rating!.toStringAsFixed(1).replaceAll('.', ','),
                        style: AppText.label,
                      ),
                    ],
                  ],
                ),
                if (vehicle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(vehicle, style: AppText.labelMuted),
                ],
              ],
            ),
          ),
          if (driver.plate != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(driver.plate!, style: AppText.label),
            ),
        ],
      ),
    );
  }
}

/// Code PIN : 4 cases, à donner au chauffeur.
class _PinBox extends ConsumerWidget {
  const _PinBox({required this.rideId});
  final String rideId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pin = ref.watch(pinProvider(rideId)).value;
    final digits = (pin ?? '••••').split('');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.pinTitle, style: AppText.eyebrow),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final d in digits) ...[
                Container(
                  width: 46,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppDimens.radiusField),
                    border: Border.all(color: AppColors.border, width: 1.5),
                  ),
                  child: Text(d, style: AppText.title),
                ),
                const SizedBox(width: 10),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(S.pinHint, style: AppText.small),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.ride});
  final LiveRide ride;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(ride.category.label, style: AppText.label)),
            Text(
              formatFcfa(ride.price),
              style: AppText.label.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        if (ride.feesDue > 0) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(S.pendingFeesShort, style: AppText.labelMuted),
              ),
              Text(
                formatFcfa(ride.feesDue),
                style: AppText.label.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: Text('${S.cash} • ${S.cashHint}', style: AppText.small),
        ),
      ],
    );
  }
}
