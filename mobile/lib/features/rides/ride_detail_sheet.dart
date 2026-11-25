import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../data/models.dart';

Future<void> showRideDetail(BuildContext context, Ride ride) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => RideDetailSheet(ride: ride),
  );
}

/// Feuille du bas : détail d'une course.
class RideDetailSheet extends StatelessWidget {
  const RideDetailSheet({super.key, required this.ride});
  final Ride ride;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.rideDetail, style: AppText.eyebrow),
                      const SizedBox(height: 6),
                      Text(
                        formatRideDate(ride.createdAt),
                        style: AppText.titleMedium,
                      ),
                    ],
                  ),
                ),
                Material(
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.of(context).pop(),
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(Icons.close, size: 18, color: AppColors.navy),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppDimens.radiusCard),
              ),
              child: Column(
                children: [
                  _Line(label: S.category, value: ride.category.label),
                  const _Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ride.pickup, style: AppText.heading),
                          const SizedBox(height: 4),
                          Text(S.to, style: AppText.small),
                          const SizedBox(height: 4),
                          Text(ride.dropoff, style: AppText.heading),
                        ],
                      ),
                    ),
                  ),
                  const _Divider(),
                  _Line(label: S.amount, value: formatFcfa(ride.amount)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Le reçu n'a pas encore de maquette : bouton en place, sans écran.
            OutlineButtonX(label: S.viewReceipt, onPressed: () {}),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Text(label, style: AppText.body.copyWith(fontSize: 13)),
          const Spacer(),
          Text(value, style: AppText.heading.copyWith(fontSize: 15)),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: AppColors.border);
}
