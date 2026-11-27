import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../data/providers.dart';
import '../../data/ride_models.dart';

Future<void> showCancelSheet(BuildContext context, LiveRide ride) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => CancelSheet(ride: ride),
  );
}

/// Confirmation d'annulation avec avertissement sur les frais éventuels.
class CancelSheet extends ConsumerStatefulWidget {
  const CancelSheet({super.key, required this.ride});
  final LiveRide ride;

  @override
  ConsumerState<CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends ConsumerState<CancelSheet> {
  bool _loading = false;
  String? _error;

  Future<void> _cancel() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fee = await ref
          .read(orderRepositoryProvider)
          .cancelRide(widget.ride.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      if (fee > 0) {
        messenger.showSnackBar(
          SnackBar(content: Text(S.cancelFeeCharged(formatFcfa(fee)))),
        );
      }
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
    final config = ref.watch(orderConfigProvider).value;
    final assigned = widget.ride.assignedAt;
    // Gratuit tant que le délai fixé par le serveur n'est pas dépassé.
    final free =
        config == null ||
        assigned == null ||
        DateTime.now().isBefore(
          assigned.add(Duration(seconds: config.freeCancelSeconds)),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.cancelConfirmTitle, style: AppText.titleMedium),
            const SizedBox(height: 10),
            Text(
              free
                  ? S.cancelWarningFree
                  : S.cancelWarningFee(formatFcfa(config.cancelFee)),
              style: AppText.body,
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: AppText.labelMuted.copyWith(color: AppColors.danger),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: S.cancelYes,
              loading: _loading,
              onPressed: _cancel,
            ),
            const SizedBox(height: 10),
            OutlineButtonX(
              label: S.cancelKeep,
              onPressed: _loading ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
