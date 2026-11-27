import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'map_preview.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _askedName = false;

  @override
  void initState() {
    super.initState();
    // Première connexion : le nom est encore celui par défaut -> on le demande.
    ref.listenManual(profileProvider, fireImmediately: true, (_, next) {
      if (_askedName || next.isLoading || !next.hasValue) return;
      if (next.requireValue.name != defaultPassengerName) return;
      _askedName = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.push(Routes.name);
      });
    });
    // À l'ouverture : si une course est en cours, on la reprend (une seule fois).
    ref.listenManual(activeRideProvider, fireImmediately: true, (_, next) {
      if (ref.read(rideResumeDoneProvider) || !next.hasValue) return;
      ref.read(rideResumeDoneProvider.notifier).set();
      final ride = next.value;
      if (ride == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.push(Routes.rideOf(ride.id));
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _Header(name: profile.value?.firstName),
            Expanded(
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: const MapPreview(),
                  ),
                  // La carte reste fixe ; seule la carte du trajet défile.
                  Positioned.fill(
                    top: 191,
                    child: SingleChildScrollView(
                      child: _TripCard(
                        // Choisir une destination ouvre l'écran de commande.
                        onPick: (l) => context.push(Routes.order, extra: l),
                        onOpenOrder: () => context.push(Routes.order),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name});
  final String? name;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
                Text(name ?? ' ', style: AppText.heading),
              ],
            ),
          ),
          // Ouvre l'onglet Profil, comme sur la maquette.
          Material(
            color: AppColors.chip,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => context.go(Routes.profile),
              child: const SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  Icons.person_outline,
                  size: 20,
                  color: AppColors.navy,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TripCard extends ConsumerWidget {
  const _TripCard({required this.onPick, required this.onOpenOrder});
  final ValueChanged<Landmark> onPick;
  final VoidCallback onOpenOrder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final landmarks = ref.watch(landmarksProvider);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppDimens.pagePadding,
        22,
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
        children: [
          Text(S.newTrip, style: AppText.eyebrow),
          const SizedBox(height: 6),
          Text(S.whereTo, style: AppText.titleMedium),
          const SizedBox(height: 16),
          _RouteBox(onTap: onOpenOrder),
          const SizedBox(height: 18),
          Text(S.popularDestinations, style: AppText.eyebrowMuted),
          const SizedBox(height: 10),
          AsyncView<List<Landmark>>(
            value: landmarks,
            onRetry: () => ref.invalidate(landmarksProvider),
            builder: (list) => SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) =>
                    _LandmarkChip(landmark: list[i], onTap: onPick),
              ),
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: () => ref.read(recenterRequestProvider.notifier).bump(),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.near_me_outlined,
                    size: 15,
                    color: AppColors.navy,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      S.recenter,
                      style: AppText.label.copyWith(color: AppColors.navy),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteBox extends StatelessWidget {
  const _RouteBox({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppDimens.radiusField),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppDimens.radiusField),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.departure, style: AppText.small),
                      const SizedBox(height: 2),
                      Text(
                        S.myPosition,
                        style: AppText.heading.copyWith(fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 5, top: 4, bottom: 4),
                child: Container(
                  width: 1.5,
                  height: 14,
                  color: AppColors.border,
                ),
              ),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.destination, style: AppText.small),
                      const SizedBox(height: 2),
                      Text(
                        S.chooseDestination,
                        style: AppText.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LandmarkChip extends StatelessWidget {
  const _LandmarkChip({required this.landmark, required this.onTap});
  final Landmark landmark;
  final ValueChanged<Landmark> onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.chip,
      borderRadius: BorderRadius.circular(AppDimens.radiusChip),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDimens.radiusChip),
        onTap: () => onTap(landmark),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(
            child: Text(
              landmark.name,
              style: AppText.label.copyWith(fontSize: 13),
            ),
          ),
        ),
      ),
    );
  }
}
