import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/geo_point.dart';
import '../../data/location_service.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Pourquoi on n'a pas pu passer en ligne.
enum OnlineProblem { permissionDenied, gpsDisabled, network }

class OnlineState {
  const OnlineState({
    this.online = false,
    this.busy = false,
    this.problem,
    this.position,
  });

  final bool online;
  final bool busy;
  final OnlineProblem? problem;
  final GeoPoint? position;
}

/// Intervalle d'envoi de la position (docs/API.md) : 10 s, 5 s pendant une course.
const idleSendInterval = Duration(seconds: 10);
const rideSendInterval = Duration(seconds: 5);

/// En ligne / hors ligne et envoi de la position dans `driverLocations/{uid}`.
/// Vit tant que l'app est ouverte (la position n'est envoyée qu'au premier plan).
class OnlineController extends Notifier<OnlineState> {
  Timer? _timer;
  StreamSubscription<GeoPoint>? _sub;
  VehicleClass? _class;
  GeoPoint? _last;
  Duration _interval = idleSendInterval;

  @override
  OnlineState build() {
    ref.onDispose(_stop);
    return const OnlineState();
  }

  Future<void> goOnline(VehicleClass vehicleClass) async {
    if (state.online || state.busy) return;
    state = const OnlineState(busy: true);
    final location = ref.read(locationServiceProvider);
    try {
      switch (await location.ensureAccess()) {
        case LocationAccess.denied:
          state = const OnlineState(problem: OnlineProblem.permissionDenied);
          return;
        case LocationAccess.disabled:
          state = const OnlineState(problem: OnlineProblem.gpsDisabled);
          return;
        case LocationAccess.granted:
          break;
      }
      final position = await location.current();
      await ref
          .read(presenceRepositoryProvider)
          .setOnline(vehicleClass, position);
      _class = vehicleClass;
      _last = position;
      state = OnlineState(online: true, position: position);
      _sub = location.watch().listen((p) {
        _last = p;
        state = OnlineState(online: true, position: p);
      });
      _restartTimer();
    } catch (_) {
      state = const OnlineState(problem: OnlineProblem.network);
    }
  }

  Future<void> goOffline() async {
    if (!state.online) return;
    _stop();
    state = const OnlineState(busy: true);
    try {
      await ref.read(presenceRepositoryProvider).setOffline();
    } catch (_) {
      // Le serveur passe de toute façon hors ligne une position vieille de 90 s.
    }
    state = const OnlineState();
  }

  /// Pendant une course on envoie toutes les 5 s au lieu de 10 s.
  void setRideMode(bool inRide) {
    _interval = inRide ? rideSendInterval : idleSendInterval;
    if (state.online) _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) async {
      final c = _class;
      final p = _last;
      if (c == null || p == null) return;
      try {
        await ref.read(presenceRepositoryProvider).sendPosition(c, p);
      } catch (_) {
        // Réseau faible : on réessaiera au prochain envoi.
      }
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _sub?.cancel();
    _sub = null;
  }
}

final onlineProvider = NotifierProvider<OnlineController, OnlineState>(
  OnlineController.new,
);
