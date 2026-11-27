import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/scroll_fill.dart';
import '../../data/models.dart';
import '../../data/ride_models.dart';

/// Course sans chauffeur (`no_driver`) ou annulée (`cancelled`).
class EndedView extends StatelessWidget {
  const EndedView({super.key, required this.ride});
  final LiveRide ride;

  bool get _noDriver => ride.state == RideState.noDriver;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ScrollFill(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            48,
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
                  child: Icon(
                    _noDriver ? Icons.search_off : Icons.close,
                    size: 36,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _noDriver ? S.noDriverTitle : S.cancelledTitle,
                textAlign: TextAlign.center,
                style: AppText.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                _noDriver ? S.noDriverHint : S.cancelledHint,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(fontSize: 13),
              ),
              const Spacer(),
              const SizedBox(height: 24),
              if (_noDriver) ...[
                PrimaryButton(
                  label: S.reorder,
                  onPressed: () => context.pushReplacement(
                    Routes.order,
                    // Même destination que la course précédente.
                    extra: Landmark(
                      id: ride.dropoff.landmarkId ?? '',
                      name: ride.dropoff.label,
                      lat: ride.dropoff.lat,
                      lng: ride.dropoff.lng,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlineButtonX(
                  label: S.backHome,
                  onPressed: () => context.go(Routes.home),
                ),
              ] else
                PrimaryButton(
                  label: S.backHome,
                  onPressed: () => context.go(Routes.home),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
