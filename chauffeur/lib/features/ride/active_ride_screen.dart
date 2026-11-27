import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/map/map_pins.dart';
import '../../core/map/map_provider.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/pin_entry.dart';
import '../../data/ride_models.dart';
import '../../data/providers.dart';
import '../home/online_controller.dart';
import 'completion.dart';

/// Course acceptée : vers le passager → arrivé (PIN) → en cours → fin.
/// Écran sans maquette.
class ActiveRideScreen extends ConsumerWidget {
  const ActiveRideScreen({super.key, required this.rideId});
  final String rideId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ride = ref.watch(driverRideProvider(rideId));
    return AsyncView<DriverRide?>(
      value: ride,
      loadingLabel: S.loading,
      onRetry: () => ref.invalidate(driverRideProvider(rideId)),
      builder: (r) {
        if (r == null) return const SizedBox.shrink();
        return Column(
          children: [
            Expanded(child: _RideMap(ride: r)),
            _RideCard(ride: r),
          ],
        );
      },
    );
  }
}

/// Carte : départ, arrivée et position du chauffeur.
class _RideMap extends ConsumerStatefulWidget {
  const _RideMap({required this.ride});
  final DriverRide ride;

  @override
  ConsumerState<_RideMap> createState() => _RideMapState();
}

class _RideMapState extends ConsumerState<_RideMap> {
  late final MapViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(mapProviderProvider).createController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(onlineProvider, (_, next) {
      final p = next.position;
      if (p != null) _controller.moveTo(p);
    });
    final me = ref.watch(onlineProvider).position;
    final r = widget.ride;
    final pickup = GeoPoint(r.pickup.lat, r.pickup.lng);
    final dropoff = GeoPoint(r.dropoff.lat, r.dropoff.lng);
    final toPassenger = r.state != DriverRideState.inProgress;
    return ref
        .watch(mapProviderProvider)
        .build(
          controller: _controller,
          center: me ?? (toPassenger ? pickup : dropoff),
          zoom: 14,
          pins: [
            MapPin(point: pickup, child: const StartPin()),
            MapPin(point: dropoff, size: 26, child: const EndPin()),
            if (me != null)
              MapPin(point: me, size: 32, child: const DriverPin()),
          ],
        );
  }
}

class _RideCard extends ConsumerStatefulWidget {
  const _RideCard({required this.ride});
  final DriverRide ride;

  @override
  ConsumerState<_RideCard> createState() => _RideCardState();
}

class _RideCardState extends ConsumerState<_RideCard> {
  final _pin = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  /// Exécute une action serveur avec chargement et message d'erreur clair.
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) setState(() => _busy = false);
    } on PinException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.failure == PinFailure.wrong ? S.pinWrong : S.pinTooMany;
      });
      if (e.failure == PinFailure.wrong) _pin.clear();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = S.rideActionError;
      });
    }
  }

  Future<void> _finish() => _run(() async {
    final result = await ref
        .read(rideRepositoryProvider)
        .completeRide(widget.ride.id);
    // Le montant à encaisser s'affiche, même si la course quitte le dossier.
    ref.read(completionProvider.notifier).show(result);
  });

  Future<void> _confirmCancel() {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.cancelRideTitle, style: AppText.titleMedium),
              const SizedBox(height: 10),
              Text(S.cancelRideHint, style: AppText.body),
              const SizedBox(height: 20),
              PrimaryButton(
                label: S.cancelYes,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _run(
                    () => ref
                        .read(rideRepositoryProvider)
                        .cancelRide(widget.ride.id),
                  );
                },
              ),
              const SizedBox(height: 10),
              OutlineButtonX(
                label: S.cancelKeep,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _title => switch (widget.ride.state) {
    DriverRideState.driverAssigned => S.toPassengerTitle,
    DriverRideState.driverArrived => S.passengerHere,
    DriverRideState.inProgress => S.rideInProgress,
    DriverRideState.completed => S.rideDone,
    DriverRideState.cancelled => S.rideCancelledTitle,
  };

  @override
  Widget build(BuildContext context) {
    final r = widget.ride;
    final repo = ref.read(rideRepositoryProvider);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppDimens.pagePadding,
        20,
        AppDimens.pagePadding,
        20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: AppColors.shadowSoft, blurRadius: 14)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_title, style: AppText.titleMedium),
          const SizedBox(height: 14),
          if (r.passengerName != null && r.passengerName!.isNotEmpty) ...[
            Text(S.passengerLabel, style: AppText.small),
            const SizedBox(height: 2),
            Text(
              r.passengerName!,
              style: AppText.heading.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 10),
          ],
          // Où aller : le départ avant la prise en charge, ensuite l'arrivée.
          Text(
            r.state == DriverRideState.inProgress
                ? S.dropoffLabel
                : S.pickupLabel,
            style: AppText.small,
          ),
          const SizedBox(height: 2),
          Text(
            r.state == DriverRideState.inProgress
                ? r.dropoff.label
                : r.pickup.label,
            style: AppText.heading.copyWith(fontSize: 15),
          ),
          if (r.state == DriverRideState.driverArrived) ...[
            const SizedBox(height: 16),
            Text(S.askPin, style: AppText.eyebrowMuted),
            const SizedBox(height: 10),
            PinEntry(controller: _pin, onChanged: (_) => setState(() {})),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: AppText.labelMuted.copyWith(color: AppColors.danger),
            ),
          ],
          const SizedBox(height: 16),
          switch (r.state) {
            DriverRideState.driverAssigned => PrimaryButton(
              label: S.iArrived,
              loading: _busy,
              onPressed: () => _run(() => repo.arrived(r.id)),
            ),
            DriverRideState.driverArrived => PrimaryButton(
              label: S.startRide,
              loading: _busy,
              onPressed: _pin.text.length == 4
                  ? () => _run(() => repo.startRide(r.id, _pin.text))
                  : null,
            ),
            DriverRideState.inProgress => PrimaryButton(
              label: S.finishRide,
              loading: _busy,
              onPressed: _finish,
            ),
            _ => const SizedBox.shrink(),
          },
          // Annulation possible seulement avant le démarrage.
          if (r.state == DriverRideState.driverAssigned ||
              r.state == DriverRideState.driverArrived) ...[
            const SizedBox(height: 10),
            OutlineButtonX(
              label: S.cancelRide,
              onPressed: _busy ? null : _confirmCancel,
            ),
          ],
        ],
      ),
    );
  }
}
