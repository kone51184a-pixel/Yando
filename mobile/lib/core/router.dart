import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models.dart';
import '../data/providers.dart';
import '../features/auth/phone_screen.dart';
import '../features/order/order_screen.dart';
import '../features/ride/ride_screen.dart';
import '../features/auth/verify_screen.dart';
import '../features/home/home_screen.dart';
import '../features/intro/intro_screen.dart';
import '../features/profile/name_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/profile/security_screen.dart';
import '../features/rides/rides_screen.dart';
import '../features/shell/app_shell.dart';

abstract final class Routes {
  static const intro = '/';
  static const phone = '/connexion';
  static const verify = '/verification';
  static const home = '/accueil';
  static const rides = '/courses';
  static const profile = '/profil';
  static const security = '/securite';
  static const name = '/nom';
  static const order = '/commande';
  static const ride = '/course/:id';
  static String rideOf(String id) => '/course/$id';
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

  const publicPaths = {Routes.intro, Routes.phone, Routes.verify};

  return GoRouter(
    initialLocation: Routes.intro,
    refreshListenable: refresh,
    redirect: (context, state) {
      final isPublic = publicPaths.contains(state.matchedLocation);
      if (auth.isSignedIn && isPublic) return Routes.home;
      if (!auth.isSignedIn && !isPublic) return Routes.intro;
      return null;
    },
    routes: [
      GoRoute(path: Routes.intro, builder: (_, _) => const IntroScreen()),
      GoRoute(path: Routes.phone, builder: (_, _) => const PhoneScreen()),
      GoRoute(path: Routes.verify, builder: (_, _) => const VerifyScreen()),
      GoRoute(path: Routes.security, builder: (_, _) => const SecurityScreen()),
      GoRoute(path: Routes.name, builder: (_, _) => const NameScreen()),
      GoRoute(
        path: Routes.order,
        builder: (_, state) => OrderScreen(initial: state.extra as Landmark?),
      ),
      GoRoute(
        path: Routes.ride,
        builder: (_, state) => RideScreen(rideId: state.pathParameters['id']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.rides,
                builder: (_, _) => const RidesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
