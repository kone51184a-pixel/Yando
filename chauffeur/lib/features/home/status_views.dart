import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/scroll_fill.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Dossier en attente de validation par l'admin.
class PendingView extends ConsumerWidget {
  const PendingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => _StatusBody(
    icon: Icons.hourglass_empty,
    title: S.pendingTitle,
    hint: S.pendingHint,
    onLogout: () => ref.read(authRepositoryProvider).signOut(),
  );
}

/// Dossier refusé ou compte suspendu.
class BlockedView extends ConsumerWidget {
  const BlockedView({super.key, required this.account});
  final DriverAccount account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suspended = account.status == DriverStatus.suspended;
    return _StatusBody(
      icon: Icons.block,
      title: suspended ? S.suspendedTitle : S.rejectedTitle,
      hint: suspended ? S.suspendedHint : S.rejectedHint,
      reason: account.reason,
      onLogout: () => ref.read(authRepositoryProvider).signOut(),
    );
  }
}

class _StatusBody extends StatelessWidget {
  const _StatusBody({
    required this.icon,
    required this.title,
    required this.hint,
    required this.onLogout,
    this.reason,
  });
  final IconData icon;
  final String title;
  final String hint;
  final String? reason;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ScrollFill(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            64,
            AppDimens.pagePadding,
            20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: AppColors.chip,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 36, color: AppColors.navy),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppText.titleMedium,
              ),
              const SizedBox(height: 10),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(fontSize: 13),
              ),
              if (reason != null && reason!.isNotEmpty) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppDimens.radiusField),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.reasonLabel, style: AppText.eyebrowMuted),
                      const SizedBox(height: 6),
                      Text(reason!, style: AppText.label),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              const SizedBox(height: 24),
              OutlineButtonX(label: S.logout, onPressed: onLogout),
            ],
          ),
        ),
      ),
    );
  }
}
