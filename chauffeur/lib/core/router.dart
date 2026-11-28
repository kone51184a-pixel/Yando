import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../features/auth/phone_screen.dart';
import '../features/auth/verify_screen.dart';
import '../features/account/account_screen.dart';
import '../features/earnings/earnings_screen.dart';
import '../features/home/home_gate.dart';

abstract final class Routes {
  static const phone = '/connexion';
  static const verify = '/verification';
  static const home = '/';
  static const earnings = '/gains';
  static const account = '/compte';
}

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Stream<bool> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<bool> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final refresh = _AuthRefresh(auth.signedInChanges);
  ref.onDispose(refresh.dispose);

  const publicPaths = {Routes.phone, Routes.verify};

  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final isPublic = publicPaths.contains(state.matchedLocation);
      if (auth.isSignedIn && isPublic) return Routes.home;
      if (!auth.isSignedIn && !isPublic) return Routes.phone;
      return null;
    },
    routes: [
      GoRoute(path: Routes.phone, builder: (_, _) => const PhoneScreen()),
      GoRoute(path: Routes.verify, builder: (_, _) => const VerifyScreen()),
      GoRoute(path: Routes.home, builder: (_, _) => const HomeGate()),
      GoRoute(path: Routes.earnings, builder: (_, _) => const EarningsScreen()),
      GoRoute(path: Routes.account, builder: (_, _) => const AccountScreen()),
    ],
  );
});
