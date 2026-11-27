import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/back_button_square.dart';
import '../../core/widgets/buttons.dart';
import '../../data/models.dart';
import '../../data/order_models.dart';
import '../../data/providers.dart';

/// Commande d'une course : destination (recherche + repères), gamme et prix
/// (`estimatePrice`), paiement en espèces. Écran sans maquette.
class OrderScreen extends ConsumerStatefulWidget {
  const OrderScreen({super.key, this.initial});

  /// Destination déjà choisie (depuis l'accueil).
  final Landmark? initial;

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  final _search = TextEditingController();
  Landmark? _destination;
  RideCategory _category = RideCategory.standard;
  bool _ordering = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _destination = widget.initial;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _messageFor(OrderFailure f) => switch (f) {
    OrderFailure.outOfRange => S.orderOutOfRange,
    OrderFailure.tooManyOrders => S.orderTooMany,
    OrderFailure.activeRide => S.orderActiveRide,
    OrderFailure.other => S.errorGeneric,
  };

  Future<void> _order() async {
    final dest = _destination;
    if (dest == null) return;
    setState(() {
      _ordering = true;
      _error = null;
    });
    final pickup = ref.read(pickupPointProvider);
    try {
      final created = await ref
          .read(orderRepositoryProvider)
          .createRide(
            pickup: Place(
              lat: pickup.lat,
              lng: pickup.lng,
              label: S.myPosition,
            ),
            dropoff: Place(
              lat: dest.lat,
              lng: dest.lng,
              label: dest.name,
              landmarkId: dest.id,
            ),
            category: _category,
          );
      if (!mounted) return;
      context.pushReplacement(Routes.rideOf(created.rideId));
    } on OrderException catch (e) {
      if (!mounted) return;
      // Une course est déjà en cours : on l'ouvre.
      if (e.failure == OrderFailure.activeRide && e.rideId != null) {
        context.pushReplacement(Routes.rideOf(e.rideId!));
        return;
      }
      setState(() {
        _ordering = false;
        _error = _messageFor(e.failure);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _ordering = false;
        _error = S.errorNetwork;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dest = _destination;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding,
                16,
                AppDimens.pagePadding,
                0,
              ),
              child: Row(
                children: [
                  const BackButtonSquare(),
                  const SizedBox(width: 14),
                  Expanded(child: Text(S.whereTo, style: AppText.titleMedium)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.pagePadding,
                  18,
                  AppDimens.pagePadding,
                  16,
                ),
                children: dest == null ? _pickPlace() : _chooseRide(dest),
              ),
            ),
            if (dest != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.pagePadding,
                  8,
                  AppDimens.pagePadding,
                  16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Erreur juste au-dessus du bouton, toujours visible.
                    if (_error != null) ...[
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: AppText.labelMuted.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    PrimaryButton(
                      label: S.order,
                      loading: _ordering,
                      onPressed: _order,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---- Étape 1 : choisir la destination -------------------------------

  List<Widget> _pickPlace() {
    final landmarks = ref.watch(landmarksProvider);
    return [
      const _TripCard(destinationName: null),
      const SizedBox(height: 16),
      _SearchField(controller: _search, onChanged: (_) => setState(() {})),
      const SizedBox(height: 18),
      Text(S.placesTitle, style: AppText.eyebrowMuted),
      const SizedBox(height: 6),
      AsyncView<List<Landmark>>(
        value: landmarks,
        onRetry: () => ref.invalidate(landmarksProvider),
        builder: (all) {
          final q = _fold(_search.text.trim());
          final shown = q.isEmpty
              ? all
              : all.where((l) => _fold(l.name).contains(q)).toList();
          if (shown.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text(S.noPlaceFound, style: AppText.body)),
            );
          }
          return Column(
            children: [
              for (final l in shown)
                _PlaceRow(
                  landmark: l,
                  onTap: () => setState(() {
                    _destination = l;
                    _error = null;
                  }),
                ),
            ],
          );
        },
      ),
    ];
  }

  // ---- Étape 2 : gamme, prix, paiement --------------------------------

  List<Widget> _chooseRide(Landmark dest) {
    final estimate = ref.watch(
      estimateProvider((lat: dest.lat, lng: dest.lng)),
    );
    return [
      _TripCard(
        destinationName: dest.name,
        onChange: () => setState(() {
          _destination = null;
          _error = null;
        }),
      ),
      const SizedBox(height: 18),
      AsyncView<PriceEstimate>(
        value: estimate,
        loadingLabel: S.estimating,
        onRetry: () =>
            ref.invalidate(estimateProvider((lat: dest.lat, lng: dest.lng))),
        builder: (e) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.distanceDuration(
                e.distanceKm.toStringAsFixed(1).replaceAll('.', ','),
                e.durationMin,
              ),
              style: AppText.labelMuted,
            ),
            const SizedBox(height: 16),
            Text(S.chooseRide, style: AppText.eyebrowMuted),
            const SizedBox(height: 8),
            for (final c in RideCategory.values)
              if (e.prices.containsKey(c))
                _RideOption(
                  category: c,
                  price: e.prices[c]!,
                  selected: c == _category,
                  onTap: () => setState(() => _category = c),
                ),
            if (e.pendingFees > 0) ...[
              const SizedBox(height: 8),
              _PendingFees(amount: e.pendingFees),
            ],
          ],
        ),
      ),
      const SizedBox(height: 18),
      Text(S.payment, style: AppText.eyebrowMuted),
      const SizedBox(height: 8),
      const _CashRow(),
    ];
  }
}

/// Minuscules sans accents, pour la recherche.
String _fold(String s) {
  const from = 'àâäéèêëîïôöùûüç';
  const to = 'aaaeeeeiioouuuc';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    b.write(i >= 0 ? to[i] : ch);
  }
  return b.toString();
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.destinationName, this.onChange});
  final String? destinationName;
  final VoidCallback? onChange;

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
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.navy, width: 2.5),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.departure, style: AppText.small),
                    const SizedBox(height: 2),
                    Text(
                      S.myPosition,
                      style: AppText.heading.copyWith(fontSize: 15),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (destinationName != null) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 5, top: 4, bottom: 4),
                child: Container(
                  width: 1.5,
                  height: 14,
                  color: AppColors.border,
                ),
              ),
            ),
            Row(
              children: [
                const Icon(
                  Icons.place_outlined,
                  size: 16,
                  color: AppColors.orange,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.destination, style: AppText.small),
                      const SizedBox(height: 2),
                      Text(
                        destinationName!,
                        style: AppText.heading.copyWith(fontSize: 15),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onChange,
                  child: Text(
                    S.changeDestination,
                    style: AppText.label.copyWith(color: AppColors.orange),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radiusField),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, size: 20, color: AppColors.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: AppText.label.copyWith(fontSize: 15),
              cursorColor: AppColors.orange,
              decoration: InputDecoration(
                hintText: S.searchPlace,
                hintStyle: AppText.label.copyWith(
                  fontSize: 15,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({required this.landmark, required this.onTap});
  final Landmark landmark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.chip,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.place_outlined,
                size: 18,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                landmark.name,
                style: AppText.heading.copyWith(fontSize: 14),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _RideOption extends StatelessWidget {
  const _RideOption({
    required this.category,
    required this.price,
    required this.selected,
    required this.onTap,
  });
  final RideCategory category;
  final int price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? AppColors.orange : AppColors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.chip,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    category == RideCategory.motoExpress
                        ? Icons.near_me_outlined
                        : Icons.directions_car_outlined,
                    size: 18,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    category.label,
                    style: AppText.heading.copyWith(fontSize: 15),
                  ),
                ),
                Text(
                  formatFcfa(price),
                  style: AppText.label.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PendingFees extends StatelessWidget {
  const _PendingFees({required this.amount});
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(AppDimens.radiusField),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  S.pendingFeesTitle,
                  style: AppText.label.copyWith(fontSize: 13),
                ),
              ),
              Text(
                formatFcfa(amount),
                style: AppText.label.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(S.pendingFeesHint, style: AppText.small),
        ],
      ),
    );
  }
}

class _CashRow extends StatelessWidget {
  const _CashRow();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimens.radiusField),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.payments_outlined, size: 20, color: AppColors.navy),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.cash, style: AppText.heading.copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                Text(S.cashHint, style: AppText.small),
              ],
            ),
          ),
          const Icon(Icons.check_circle, size: 20, color: AppColors.orange),
        ],
      ),
    );
  }
}
