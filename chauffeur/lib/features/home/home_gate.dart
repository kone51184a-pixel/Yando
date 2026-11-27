import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../register/register_screen.dart';
import 'home_screen.dart';
import 'status_views.dart';

/// Aiguillage selon le dossier du chauffeur : inscription, attente,
/// refus/suspension, ou accueil une fois validé.
class HomeGate extends ConsumerStatefulWidget {
  const HomeGate({super.key});

  @override
  ConsumerState<HomeGate> createState() => _HomeGateState();
}

class _HomeGateState extends ConsumerState<HomeGate> {
  @override
  void initState() {
    super.initState();
    // Dès que l'admin valide le dossier, on recharge les droits du compte
    // (`getIdToken(true)`) avant d'appeler les fonctions chauffeur.
    ref.listenManual(driverAccountProvider, (prev, next) {
      final was = prev?.value?.status;
      final now = next.value?.status;
      if (now == DriverStatus.approved && was != DriverStatus.approved) {
        ref.read(driverRepositoryProvider).refreshClaims();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(driverAccountProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: AsyncView<DriverAccount?>(
        value: account,
        onRetry: () => ref.invalidate(driverAccountProvider),
        builder: (a) {
          if (a == null) return const RegisterScreen();
          return switch (a.status) {
            DriverStatus.pending => const PendingView(),
            DriverStatus.approved => const HomeScreen(),
            DriverStatus.rejected ||
            DriverStatus.suspended => BlockedView(account: a),
          };
        },
      ),
    );
  }
}
