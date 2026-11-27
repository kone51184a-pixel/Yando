import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/scroll_fill.dart';
import '../../data/providers.dart';
import '../../data/ride_models.dart';

/// Fin de course : montant à régler en espèces, note de 1 à 5 étoiles.
class CompletedView extends ConsumerStatefulWidget {
  const CompletedView({super.key, required this.ride});
  final LiveRide ride;

  @override
  ConsumerState<CompletedView> createState() => _CompletedViewState();
}

class _CompletedViewState extends ConsumerState<CompletedView> {
  int _stars = 0;
  bool _sending = false;
  String? _error;

  Future<void> _send() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(orderRepositoryProvider).rateRide(widget.ride.id, _stars);
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text(S.thanksRating)));
      context.go(Routes.home);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = S.errorNetwork;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.ride;
    final canRate = !ride.rated;
    return SafeArea(
      child: ScrollFill(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            32,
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
                  child: const Icon(
                    Icons.check,
                    size: 38,
                    color: AppColors.orange,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                S.completedTitle,
                textAlign: TextAlign.center,
                style: AppText.titleMedium,
              ),
              const SizedBox(height: 18),
              _Amount(ride: ride),
              if (canRate) ...[
                const SizedBox(height: 26),
                Text(
                  S.rateTitle,
                  textAlign: TextAlign.center,
                  style: AppText.heading,
                ),
                if (ride.driver != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    ride.driver!.name,
                    textAlign: TextAlign.center,
                    style: AppText.labelMuted,
                  ),
                ],
                const SizedBox(height: 12),
                _Stars(
                  value: _stars,
                  onChanged: _sending
                      ? null
                      : (n) => setState(() => _stars = n),
                ),
              ],
              const Spacer(),
              const SizedBox(height: 24),
              if (_error != null) ...[
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: AppText.labelMuted.copyWith(color: AppColors.danger),
                ),
                const SizedBox(height: 10),
              ],
              if (canRate) ...[
                PrimaryButton(
                  label: S.rateSend,
                  loading: _sending,
                  onPressed: _stars > 0 ? _send : null,
                ),
                const SizedBox(height: 10),
                OutlineButtonX(
                  label: S.skip,
                  onPressed: _sending ? null : () => context.go(Routes.home),
                ),
              ] else
                PrimaryButton(
                  label: S.backHome,
                  onPressed: () => context.go(Routes.home),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Montants du serveur : prix de la course et frais d'annulation en attente.
class _Amount extends StatelessWidget {
  const _Amount({required this.ride});
  final LiveRide ride;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimens.radiusField),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.payDriver, style: AppText.eyebrowMuted),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Text(ride.category.label, style: AppText.label)),
              Text(
                formatFcfa(ride.price),
                style: AppText.title.copyWith(fontSize: 22),
              ),
            ],
          ),
          if (ride.feesDue > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(S.pendingFeesShort, style: AppText.labelMuted),
                ),
                Text(
                  formatFcfa(ride.feesDue),
                  style: AppText.label.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            tooltip: S.starsLabel(i),
            onPressed: onChanged == null ? null : () => onChanged!(i),
            iconSize: 40,
            icon: Icon(
              i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
              color: i <= value ? AppColors.orange : AppColors.textMuted,
            ),
          ),
      ],
    );
  }
}
