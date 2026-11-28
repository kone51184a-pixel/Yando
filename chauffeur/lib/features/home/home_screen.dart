import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../core/map/map_pins.dart';
import '../../core/map/map_provider.dart';
import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'offer_card.dart';
import 'online_controller.dart';

/// Accueil du chauffeur validé : carte, statut en ligne / hors ligne.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(driverAccountProvider).value;
    final online = ref.watch(onlineProvider);
    final offer = ref.watch(offerProvider).value;
    final firstName = (account?.name ?? '').trim().split(' ').first;
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.pagePadding,
              10,
              AppDimens.pagePadding,
              10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.hello, style: AppText.labelMuted),
                      Text(
                        firstName.isEmpty ? ' ' : firstName,
                        style: AppText.heading,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => context.push(Routes.earnings),
                  child: Text(
                    S.myEarnings,
                    style: AppText.label.copyWith(color: AppColors.orange),
                  ),
                ),
              ],
            ),
          ),
          const Expanded(child: _DriverMap()),
          if (offer != null)
            OfferCard(key: ValueKey(offer.rideId), offer: offer)
          else
            _StatusCard(
              online: online,
              vehicleClass: account?.vehicleClass,
              onLogout: () => ref.read(authRepositoryProvider).signOut(),
              onToggle: () {
                final c = account?.vehicleClass;
                if (c == null) return;
                final ctrl = ref.read(onlineProvider.notifier);
                online.online ? ctrl.goOffline() : ctrl.goOnline(c);
              },
            ),
        ],
      ),
    );
  }
}

/// Carte centrée sur la position du chauffeur quand il est en ligne.
class _DriverMap extends ConsumerStatefulWidget {
  const _DriverMap();

  @override
  ConsumerState<_DriverMap> createState() => _DriverMapState();
}

class _DriverMapState extends ConsumerState<_DriverMap> {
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
    final position = ref.watch(onlineProvider).position;
    return ref
        .watch(mapProviderProvider)
        .build(
          controller: _controller,
          center: position ?? bamakoCenter,
          zoom: 14,
          pins: [
            if (position != null)
              MapPin(point: position, size: 32, child: const DriverPin()),
          ],
        );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.online,
    required this.vehicleClass,
    required this.onToggle,
    required this.onLogout,
  });
  final OnlineState online;
  final VehicleClass? vehicleClass;
  final VoidCallback onToggle;
  final VoidCallback onLogout;

  String? get _problem => switch (online.problem) {
    OnlineProblem.permissionDenied => S.problemPermission,
    OnlineProblem.gpsDisabled => S.problemGps,
    OnlineProblem.network => S.problemNetwork,
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final isOn = online.online;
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
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isOn ? AppColors.success : AppColors.textMuted,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isOn ? S.onlineTitle : S.offlineTitle,
                  style: AppText.titleMedium,
                ),
              ),
              if (vehicleClass != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.chip,
                    borderRadius: BorderRadius.circular(AppDimens.radiusChip),
                  ),
                  child: Text(vehicleClass!.label, style: AppText.label),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(isOn ? S.onlineHint : S.offlineHint, style: AppText.body),
          if (_problem != null) ...[
            const SizedBox(height: 10),
            Text(
              _problem!,
              style: AppText.labelMuted.copyWith(color: AppColors.danger),
            ),
          ],
          const SizedBox(height: 16),
          isOn
              ? OutlineButtonX(
                  label: S.goOffline,
                  onPressed: online.busy ? null : onToggle,
                )
              : PrimaryButton(
                  label: S.goOnline,
                  loading: online.busy,
                  onPressed: onToggle,
                ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                onPressed: online.busy ? null : onLogout,
                child: Text(
                  S.logout,
                  style: AppText.label.copyWith(color: AppColors.navy),
                ),
              ),
              TextButton(
                onPressed: online.busy
                    ? null
                    : () => context.push(Routes.account),
                child: Text(
                  S.security,
                  style: AppText.label.copyWith(color: AppColors.navy),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
