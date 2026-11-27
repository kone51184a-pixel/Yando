import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/map/map_pins.dart';
import '../../core/map/map_provider.dart';
import '../../data/providers.dart';
import '../../data/ride_models.dart';

/// Carte du trajet : départ, arrivée et position du chauffeur en direct
/// (`driverLocations/{driverId}`).
class TripMap extends ConsumerStatefulWidget {
  const TripMap({super.key, required this.ride});
  final LiveRide ride;

  @override
  ConsumerState<TripMap> createState() => _TripMapState();
}

class _TripMapState extends ConsumerState<TripMap> {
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
    final ride = widget.ride;
    final driverId = ride.driverId;
    GeoPoint? driver;
    if (driverId != null) {
      // La carte suit le chauffeur à chaque nouvelle position.
      ref.listen(driverLocationProvider(driverId), (_, next) {
        final p = next.value;
        if (p != null) _controller.moveTo(p);
      });
      driver = ref.watch(driverLocationProvider(driverId)).value;
    }
    final pickup = GeoPoint(ride.pickup.lat, ride.pickup.lng);
    final dropoff = GeoPoint(ride.dropoff.lat, ride.dropoff.lng);
    return ref
        .watch(mapProviderProvider)
        .build(
          controller: _controller,
          center: driver ?? pickup,
          zoom: 14,
          pins: [
            MapPin(point: pickup, child: const StartPin()),
            MapPin(point: dropoff, size: 26, child: const EndPin()),
            if (driver != null)
              MapPin(point: driver, size: 32, child: const DriverPin()),
          ],
        );
  }
}
