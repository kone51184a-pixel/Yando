import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/scroll_fill.dart';
import '../../data/providers.dart';
import '../../data/ride_models.dart';
import 'ride_summary_card.dart';

/// Recherche du chauffeur : compte à rebours, résumé, annulation gratuite.
class SearchingView extends ConsumerStatefulWidget {
  const SearchingView({super.key, required this.ride});
  final LiveRide ride;

  @override
  ConsumerState<SearchingView> createState() => _SearchingViewState();
}

class _SearchingViewState extends ConsumerState<SearchingView> {
  bool _cancelling = false;
  String? _error;

  Future<void> _cancel() async {
    setState(() {
      _cancelling = true;
      _error = null;
    });
    try {
      await ref.read(orderRepositoryProvider).cancelRide(widget.ride.id);
      // Le suivi en temps réel passe la course à « annulée » : l'écran change seul.
      if (mounted) setState(() => _cancelling = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cancelling = false;
        _error = S.errorNetwork;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(orderConfigProvider);
    final started = widget.ride.createdAt ?? DateTime.now();
    final deadline = config.hasValue
        ? started.add(Duration(seconds: config.requireValue.searchSeconds))
        : null;
    return SafeArea(
      child: ScrollFill(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            24,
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
                  child: const Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(
                      color: AppColors.orange,
                      strokeWidth: 4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                S.searchingTitle,
                textAlign: TextAlign.center,
                style: AppText.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                S.searchingHint,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 14),
              if (deadline != null) Countdown(deadline: deadline),
              const SizedBox(height: 22),
              RideSummaryCard(ride: widget.ride),
              const Spacer(),
              const SizedBox(height: 20),
              if (_error != null) ...[
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: AppText.labelMuted.copyWith(color: AppColors.danger),
                ),
                const SizedBox(height: 10),
              ],
              OutlineButtonX(
                label: S.cancelRide,
                onPressed: _cancelling ? null : _cancel,
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => context.go(Routes.home),
                child: Text(
                  S.backHome,
                  style: AppText.label.copyWith(color: AppColors.navy),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Temps restant 01:12 ». À zéro : « Encore quelques instants… »
/// (c'est le serveur qui décide de la fin de la recherche).
class Countdown extends StatefulWidget {
  const Countdown({super.key, required this.deadline});
  final DateTime deadline;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  Timer? _timer;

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

  @override
  Widget build(BuildContext context) {
    final left = widget.deadline.difference(DateTime.now());
    if (left.isNegative || left == Duration.zero) {
      return Text(
        S.searchExtended,
        textAlign: TextAlign.center,
        style: AppText.labelMuted,
      );
    }
    final m = left.inMinutes.toString().padLeft(2, '0');
    final s = (left.inSeconds % 60).toString().padLeft(2, '0');
    return Column(
      children: [
        Text(S.timeLeft, style: AppText.small),
        const SizedBox(height: 2),
        Text('$m:$s', style: AppText.title.copyWith(fontSize: 28)),
      ],
    );
  }
}
