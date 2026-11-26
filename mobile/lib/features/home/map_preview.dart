import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/map/map_provider.dart';
import '../../core/theme/theme.dart';
import '../../data/models.dart';

/// Carte de l'accueil : position de départ, destination choisie et bouton
/// « recentrer ». Le fournisseur de carte vient de [mapProviderProvider].
class MapPreview extends ConsumerStatefulWidget {
  const MapPreview({super.key, this.height = 215, this.destination});
  final double height;
  final Landmark? destination;

  @override
  ConsumerState<MapPreview> createState() => _MapPreviewState();
}

class _MapPreviewState extends ConsumerState<MapPreview> {
  late final MapViewController _controller;

  // Pas encore de géolocalisation : le départ est le centre de Bamako.
  static const _start = bamakoCenter;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(mapProviderProvider).createController();
  }

  @override
  void didUpdateWidget(covariant MapPreview old) {
    super.didUpdateWidget(old);
    final d = widget.destination;
    if (d != null && d != old.destination) {
      _controller.moveTo(GeoPoint(d.lat, d.lng));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.destination;
    final end = d == null ? null : GeoPoint(d.lat, d.lng);
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: ref
                .watch(mapProviderProvider)
                .build(
                  controller: _controller,
                  center: _start,
                  zoom: 13,
                  pins: [
                    const MapPin(point: _start, child: _StartPin()),
                    if (end != null)
                      MapPin(point: end, size: 26, child: const _EndPin()),
                  ],
                  // Ligne droite en attendant l'itinéraire réel (estimatePrice).
                  dashedRoute: end == null ? const [] : [_start, end],
                ),
          ),
          Positioned(
            right: 14,
            top: 14,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              elevation: 2,
              shadowColor: AppColors.shadowNavy,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _controller.moveTo(_start, zoom: 13),
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    Icons.near_me_outlined,
                    size: 18,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StartPin extends StatelessWidget {
  const _StartPin();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.navy,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.shadowNavy, blurRadius: 6),
        ],
      ),
      child: Center(
        child: Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

class _EndPin extends StatelessWidget {
  const _EndPin();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.orange,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.shadowOrange, blurRadius: 6),
        ],
      ),
      child: const Icon(Icons.place_outlined, size: 14, color: Colors.white),
    );
  }
}
