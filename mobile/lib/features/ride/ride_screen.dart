import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/buttons.dart';
import '../../data/providers.dart';
import '../../data/ride_models.dart';
import 'ended_view.dart';
import 'searching_view.dart';
import 'trip_view.dart';

/// Suivi d'une course : l'écran affiché dépend du statut (`rides/{id}.status`).
class RideScreen extends ConsumerWidget {
  const RideScreen({super.key, required this.rideId});
  final String rideId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ride = ref.watch(rideProvider(rideId));
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: AsyncView<LiveRide?>(
          value: ride,
          loadingLabel: S.loading,
          onRetry: () => ref.invalidate(rideProvider(rideId)),
          builder: (r) {
            if (r == null) return _NotFound();
            return switch (r.state) {
              RideState.searching => SearchingView(ride: r),
              RideState.noDriver || RideState.cancelled => EndedView(ride: r),
              RideState.driverAssigned ||
              RideState.driverArrived ||
              RideState.inProgress => TripView(ride: r),
              // Fin de course (note) : écran suivant.
              RideState.completed => Center(
                child: Text(S.rideInProgressSoon, style: AppText.body),
              ),
            };
          },
        ),
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppDimens.pagePadding),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            S.rideNotFound,
            textAlign: TextAlign.center,
            style: AppText.titleMedium,
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: S.backHome,
            onPressed: () => context.go(Routes.home),
          ),
        ],
      ),
    );
  }
}
