import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/back_button_square.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/scroll_fill.dart';
import '../../data/providers.dart';
import '../../data/repositories.dart';
import 'auth_state.dart';

const _codeLength = 6; // Firebase envoie un code à 6 chiffres

class VerifyScreen extends ConsumerStatefulWidget {
  const VerifyScreen({super.key});

  @override
  ConsumerState<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends ConsumerState<VerifyScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _loading = false;
  String? _error;

  bool get _complete => _controller.text.length == _codeLength;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // En cas de succès, le routeur bascule tout seul vers l'accueil.
      await ref.read(authRepositoryProvider).verifyCode(_controller.text);
    } on InvalidCodeException {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = S.codeWrong;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = S.errorNetwork;
      });
    }
  }

  Future<void> _resend() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(authRepositoryProvider)
          .sendCode(ref.read(phoneNumberProvider));
      messenger.showSnackBar(const SnackBar(content: Text(S.codeResent)));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text(S.errorNetwork)));
    }
  }

  void _help() {
    // Plan B si le SMS n'arrive pas : contenu à définir avec Ali.
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(S.helpSoon)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: ScrollFill(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDimens.pagePadding,
              16,
              AppDimens.pagePadding,
              20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: BackButtonSquare(),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.chip,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.phone_outlined,
                      color: AppColors.navy,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  S.verifyTitle,
                  textAlign: TextAlign.center,
                  style: AppText.titleMedium,
                ),
                const SizedBox(height: 10),
                Text(
                  S.verifySubtitle,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 22),
                _CodeBox(
                  controller: _controller,
                  focus: _focus,
                  onChanged: (_) => setState(() => _error = null),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: AppText.labelMuted.copyWith(color: AppColors.danger),
                  ),
                ],
                const SizedBox(height: 18),
                _HelpCard(onResend: _resend, onHelp: _help),
                const Spacer(),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: S.verifyContinue,
                  loading: _loading,
                  onPressed: _complete ? _verify : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Zone de saisie : 4 points ; chaque point devient un chiffre une fois saisi.
class _CodeBox extends StatelessWidget {
  const _CodeBox({
    required this.controller,
    required this.focus,
    required this.onChanged,
  });
  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: focus.requestFocus,
      child: Container(
        height: 68,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppDimens.radiusField),
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Champ réel, invisible : gère clavier, collage et suppression.
            Opacity(
              opacity: 0,
              child: TextField(
                controller: controller,
                focusNode: focus,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(_codeLength),
                ],
                onChanged: onChanged,
              ),
            ),
            IgnorePointer(
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _codeLength; i++) ...[
                      if (i > 0) const SizedBox(width: 14),
                      _Slot(
                        digit: i < controller.text.length
                            ? controller.text[i]
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({this.digit});
  final String? digit;

  @override
  Widget build(BuildContext context) {
    if (digit != null) {
      return SizedBox(
        width: 12,
        child: Text(
          digit!,
          textAlign: TextAlign.center,
          style: AppText.titleMedium,
        ),
      );
    }
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: AppColors.textMuted,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _HelpCard extends StatelessWidget {
  const _HelpCard({required this.onResend, required this.onHelp});
  final VoidCallback onResend;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final link = AppText.label.copyWith(color: AppColors.navy, fontSize: 11);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppDimens.radiusField),
      ),
      child: Column(
        children: [
          Text(S.noSms, style: AppText.label.copyWith(fontSize: 12)),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              TextButton(
                onPressed: onResend,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(S.resendCode, style: link),
              ),
              TextButton(
                onPressed: onHelp,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(S.getHelp, style: link),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
