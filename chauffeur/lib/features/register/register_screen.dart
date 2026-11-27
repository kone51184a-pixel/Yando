import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/text_field_box.dart';
import '../../core/widgets/yando_logo.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Inscription chauffeur : identité, véhicule, gamme, documents (écran sans maquette).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _name = TextEditingController();
  final _model = TextEditingController();
  final _color = TextEditingController();
  final _plate = TextEditingController();
  VehicleClass _class = VehicleClass.standard;
  final _photos = <DocKind, PickedPhoto>{};
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _model, _color, _plate]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _complete =>
      _name.text.trim().isNotEmpty &&
      _model.text.trim().isNotEmpty &&
      _color.text.trim().isNotEmpty &&
      _plate.text.trim().isNotEmpty &&
      DocKind.values.where((k) => k.required).every(_photos.containsKey);

  Future<void> _pick(DocKind kind) async {
    final photo = await ref.read(photoPickerProvider).pick();
    if (photo != null && mounted) setState(() => _photos[kind] = photo);
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(driverRepositoryProvider)
          .register(
            DriverRegistration(
              name: _name.text.trim(),
              vehicleClass: _class,
              model: _model.text.trim(),
              color: _color.text.trim(),
              plate: _plate.text.trim().toUpperCase(),
              photos: Map.of(_photos),
            ),
          );
      // Le dossier passe en « en attente » : l'aiguillage change l'écran seul.
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = S.registerError;
      });
    }
  }

  String _docLabel(DocKind k) => switch (k) {
    DocKind.license => S.docLicense,
    DocKind.idCard => S.docIdCard,
    DocKind.vehicleDocs => S.docVehicle,
    DocKind.profilePhoto => S.docPhoto,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.pagePadding,
                  24,
                  AppDimens.pagePadding,
                  16,
                ),
                children: [
                  const YandoLogo(),
                  const SizedBox(height: 26),
                  Text(S.registerEyebrow, style: AppText.eyebrow),
                  const SizedBox(height: 10),
                  Text(S.registerTitle, style: AppText.title),
                  const SizedBox(height: 12),
                  Text(S.registerSubtitle, style: AppText.body),
                  const SizedBox(height: 24),
                  TextFieldBox(
                    label: S.fullName,
                    hint: S.fullNameHint,
                    controller: _name,
                    maxLength: S.nameMaxLength,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 22),
                  Text(S.vehicleSection, style: AppText.eyebrowMuted),
                  const SizedBox(height: 10),
                  TextFieldBox(
                    label: S.vehicleModel,
                    hint: S.vehicleModelHint,
                    controller: _model,
                    maxLength: 60,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  TextFieldBox(
                    label: S.vehicleColor,
                    hint: S.vehicleColorHint,
                    controller: _color,
                    maxLength: 30,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  TextFieldBox(
                    label: S.vehiclePlate,
                    hint: S.vehiclePlateHint,
                    controller: _plate,
                    maxLength: 20,
                    capitalization: TextCapitalization.characters,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 22),
                  Text(S.classSection, style: AppText.eyebrowMuted),
                  const SizedBox(height: 10),
                  for (final c in VehicleClass.values)
                    _ClassOption(
                      vehicleClass: c,
                      selected: c == _class,
                      onTap: () => setState(() => _class = c),
                    ),
                  const SizedBox(height: 14),
                  Text(S.documentsSection, style: AppText.eyebrowMuted),
                  const SizedBox(height: 10),
                  for (final k in DocKind.values)
                    _PhotoRow(
                      label: _docLabel(k),
                      required: k.required,
                      added: _photos.containsKey(k),
                      onTap: () => _pick(k),
                    ),
                ],
              ),
            ),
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
                    label: S.sendFile,
                    loading: _sending,
                    onPressed: _complete ? _send : null,
                  ),
                  TextButton(
                    onPressed: _sending
                        ? null
                        : () => ref.read(authRepositoryProvider).signOut(),
                    child: Text(
                      S.logout,
                      style: AppText.label.copyWith(color: AppColors.navy),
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

class _ClassOption extends StatelessWidget {
  const _ClassOption({
    required this.vehicleClass,
    required this.selected,
    required this.onTap,
  });
  final VehicleClass vehicleClass;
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
                    vehicleClass == VehicleClass.moto
                        ? Icons.near_me_outlined
                        : Icons.directions_car_outlined,
                    size: 18,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    vehicleClass.label,
                    style: AppText.heading.copyWith(fontSize: 15),
                  ),
                ),
                if (selected)
                  const Icon(
                    Icons.check_circle,
                    size: 20,
                    color: AppColors.orange,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({
    required this.label,
    required this.required,
    required this.added,
    required this.onTap,
  });
  final String label;
  final bool required;
  final bool added;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimens.radiusField),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radiusField),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDimens.radiusField),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(
                  added ? Icons.check_circle : Icons.photo_camera_outlined,
                  size: 22,
                  color: added ? AppColors.orange : AppColors.navy,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: AppText.heading.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        added
                            ? S.docAdded
                            : (required ? S.docRequired : S.docOptional),
                        style: AppText.small,
                      ),
                    ],
                  ),
                ),
                Text(
                  S.docTake,
                  style: AppText.label.copyWith(
                    color: AppColors.orange,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
