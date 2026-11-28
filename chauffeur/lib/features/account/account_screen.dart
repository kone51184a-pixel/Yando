import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/back_button_square.dart';
import '../../core/widgets/buttons.dart';
import '../../data/providers.dart';
import '../../data/repositories.dart';
import '../home/online_controller.dart';

/// « Sécurité et confidentialité » : suppression du compte (obligatoire stores).
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            16,
            AppDimens.pagePadding,
            24,
          ),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: BackButtonSquare(),
            ),
            const SizedBox(height: 22),
            Text(S.security, style: AppText.title),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(AppDimens.radiusCard),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.deleteAccount, style: AppText.heading),
                  const SizedBox(height: 8),
                  Text(S.deleteAccountIntro, style: AppText.body),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: AppDimens.buttonHeight,
                    child: OutlinedButton(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: AppColors.surface,
                        barrierColor: AppColors.scrim,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(28),
                          ),
                        ),
                        builder: (_) => const DeleteAccountSheet(),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimens.radiusButton,
                          ),
                        ),
                      ),
                      child: Text(
                        S.deleteAccount,
                        style: AppText.buttonDark.copyWith(
                          color: AppColors.danger,
                        ),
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

/// Confirmation : appelle `deleteAccount`, puis déconnecte.
class DeleteAccountSheet extends ConsumerStatefulWidget {
  const DeleteAccountSheet({super.key});

  @override
  ConsumerState<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<DeleteAccountSheet> {
  bool _loading = false;
  String? _error;

  Future<void> _delete() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = ref.read(authRepositoryProvider);
    try {
      // Hors ligne d'abord : plus de position envoyée pour un compte supprimé.
      await ref.read(onlineProvider.notifier).goOffline();
      await auth.deleteAccount();
      // Le routeur renvoie vers la connexion dès la déconnexion.
      await auth.signOut();
      if (mounted) Navigator.of(context).pop();
    } on AccountDeletionBlocked catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        // Message du serveur (en français) s'il existe, sinon texte générique.
        _error = (e.message != null && e.message!.isNotEmpty)
            ? e.message
            : S.deleteBlocked;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = S.errorNetwork;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.deleteAccountConfirmTitle, style: AppText.titleMedium),
            const SizedBox(height: 10),
            Text(S.deleteAccountIntro, style: AppText.body),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: AppText.labelMuted.copyWith(color: AppColors.danger),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: S.deleteAccountConfirm,
              loading: _loading,
              onPressed: _delete,
            ),
            const SizedBox(height: 10),
            OutlineButtonX(
              label: S.cancel,
              onPressed: _loading ? null : () => context.pop(),
            ),
          ],
        ),
      ),
    );
  }
}
