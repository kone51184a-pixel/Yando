import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../data/providers.dart';
import '../../data/ride_models.dart';

/// Proposition de course : trajet, prix, compte à rebours, Accepter / Refuser.
class OfferCard extends ConsumerStatefulWidget {
  const OfferCard({super.key, required this.offer});
  final RideOffer offer;

  @override
  ConsumerState<OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends ConsumerState<OfferCard> {
  Timer? _timer;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration get _left => widget.offer.expiresAt.difference(DateTime.now());

  Future<void> _respond(bool accept) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(rideRepositoryProvider);
    try {
      accept
          ? await repo.acceptRide(widget.offer.rideId)
          : await repo.declineRide(widget.offer.rideId);
      // La suite arrive par le suivi en temps réel (la proposition disparaît).
    } on OfferException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = S.offerExpired;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = S.offerFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.offer;
    final seconds = _left.inSeconds.clamp(0, 999);
    final expired = _left.isNegative || _left == Duration.zero;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppDimens.pagePadding,
        20,
        AppDimens.pagePadding,
        20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: AppColors.shadowSoft, blurRadius: 14)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: Text(S.newRide, style: AppText.eyebrow)),
              Text(
                expired ? '—' : '$seconds s',
                style: AppText.title.copyWith(fontSize: 22),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(S.rideProposed, style: AppText.titleMedium),
          const SizedBox(height: 14),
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
                _Stop(
                  icon: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.navy, width: 2.5),
                    ),
                  ),
                  caption: S.pickupLabel,
                  label: o.pickup.label,
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 5, top: 4, bottom: 4),
                  child: Container(
                    width: 1.5,
                    height: 14,
                    color: AppColors.border,
                  ),
                ),
                _Stop(
                  icon: const Icon(
                    Icons.place_outlined,
                    size: 16,
                    color: AppColors.orange,
                  ),
                  caption: S.dropoffLabel,
                  label: o.dropoff.label,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: AppColors.border),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        o.distanceKm == null
                            ? ''
                            : S.awayKm(
                                o.distanceKm!
                                    .toStringAsFixed(1)
                                    .replaceAll('.', ','),
                              ),
                        style: AppText.labelMuted,
                      ),
                    ),
                    Text(
                      formatFcfa(o.price),
                      style: AppText.title.copyWith(fontSize: 22),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: AppText.labelMuted.copyWith(color: AppColors.danger),
            ),
          ],
          const SizedBox(height: 14),
          PrimaryButton(
            label: S.accept,
            loading: _busy,
            onPressed: expired ? null : () => _respond(true),
          ),
          const SizedBox(height: 10),
          OutlineButtonX(
            label: S.decline,
            onPressed: _busy ? null : () => _respond(false),
          ),
        ],
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({required this.icon, required this.caption, required this.label});
  final Widget icon;
  final String caption;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 16, child: Center(child: icon)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(caption, style: AppText.small),
              const SizedBox(height: 2),
              Text(label, style: AppText.heading.copyWith(fontSize: 15)),
            ],
          ),
        ),
      ],
    );
  }
}
