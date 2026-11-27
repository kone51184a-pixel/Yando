import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/scroll_fill.dart';
import '../../core/widgets/yando_logo.dart';
import '../../data/providers.dart';

/// « Votre nom » : demandé après la première connexion (écran sans maquette).
/// Obligatoire : pas de bouton retour.
class NameScreen extends ConsumerStatefulWidget {
  const NameScreen({super.key});

  @override
  ConsumerState<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends ConsumerState<NameScreen> {
  final _controller = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = S.nameRequired);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(profileRepositoryProvider).updateName(name);
      ref.invalidate(profileProvider);
      if (mounted) context.go(Routes.home);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = S.errorNetwork;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: ScrollFill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding,
                28,
                AppDimens.pagePadding,
                20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const YandoLogo(),
                  const SizedBox(height: 28),
                  Text(S.yourName, style: AppText.title),
                  const SizedBox(height: 12),
                  Text(S.yourNameSubtitle, style: AppText.body),
                  const SizedBox(height: 28),
                  Text(S.nameLabel, style: AppText.label),
                  const SizedBox(height: 8),
                  Container(
                    height: 54,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(
                        AppDimens.radiusField,
                      ),
                      border: Border.all(color: AppColors.border, width: 1.5),
                    ),
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _save(),
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(S.nameMaxLength),
                      ],
                      onChanged: (_) => setState(() => _error = null),
                      style: AppText.label.copyWith(fontSize: 15),
                      cursorColor: AppColors.orange,
                      decoration: InputDecoration(
                        hintText: S.nameHint,
                        hintStyle: AppText.label.copyWith(
                          fontSize: 15,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: AppText.labelMuted.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                  const Spacer(),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: S.continueLabel,
                    loading: _saving,
                    onPressed: _controller.text.trim().isEmpty ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
