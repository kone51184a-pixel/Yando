import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/map/map_pins.dart';
import '../../core/map/map_provider.dart';
import '../../core/theme/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Carte de l'accueil : position du passager, destination choisie et bouton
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

  void _recenter() {
    final p = ref.read(positionProvider).value?.point;
    _controller.moveTo(p ?? bamakoCenter, zoom: 14);
  }

  @override
  Widget build(BuildContext context) {
    // La carte se centre sur la position dès qu'elle est connue.
    ref.listen(positionProvider, (_, next) {
      final p = next.value?.point;
      if (p != null) _controller.moveTo(p, zoom: 14);
    });
    // « Recentrer sur ma position » (lien de la carte du trajet).
    ref.listen(recenterRequestProvider, (_, _) => _recenter());

    final start = ref.watch(positionProvider).value?.point;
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
                  center: start ?? bamakoCenter,
                  zoom: start == null ? 13 : 14,
                  pins: [
                    if (start != null)
                      MapPin(point: start, child: const StartPin()),
                    if (end != null)
                      MapPin(point: end, size: 26, child: const EndPin()),
                  ],
                  // Ligne droite en attendant l'itinéraire réel (estimatePrice).
                  dashedRoute: (start == null || end == null)
                      ? const []
                      : [start, end],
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
                onTap: _recenter,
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
