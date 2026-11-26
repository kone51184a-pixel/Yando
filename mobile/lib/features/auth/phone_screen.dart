import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/phone_format.dart';
import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/back_button_square.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/scroll_fill.dart';
import '../../core/widgets/yando_logo.dart';
import '../../data/providers.dart';
import 'auth_state.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  bool get _complete => phoneDigits(_controller.text).length == phoneLength;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final phone = phoneDigits(_controller.text);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendCode(phone);
      if (!mounted) return;
      ref.read(phoneNumberProvider.notifier).set(phone);
      setState(() => _loading = false);
      context.push(Routes.verify);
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BackButtonSquare(),
                const SizedBox(height: 22),
                const YandoLogo(),
                const SizedBox(height: 28),
                Text(S.loginEyebrow, style: AppText.eyebrow),
                const SizedBox(height: 10),
                Text(S.loginTitle, style: AppText.title),
                const SizedBox(height: 12),
                Text(S.loginSubtitle, style: AppText.body),
                const SizedBox(height: 28),
                Text(S.phoneLabel, style: AppText.label),
                const SizedBox(height: 8),
                _PhoneField(
                  controller: _controller,
                  onChanged: (_) => setState(() => _error = null),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: AppText.labelMuted.copyWith(color: AppColors.danger),
                  ),
                ],
                const Spacer(),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: S.receiveCode,
                  loading: _loading,
                  onPressed: _complete ? _send : null,
                ),
                if (kDebugMode) ...[
                  const SizedBox(height: 10),
                  OutlineButtonX(
                    label: S.continueDemo,
                    // Réservé au développement (kDebugMode) : absent en release.
                    onPressed: () =>
                        ref.read(authRepositoryProvider).verifyCode(''),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneField extends StatelessWidget {
  const _PhoneField({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimens.radiusField),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Container(
            width: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(right: BorderSide(color: AppColors.border)),
            ),
            child: Text(
              S.phonePrefix,
              style: AppText.label.copyWith(fontSize: 14),
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              keyboardType: TextInputType.number,
              inputFormatters: [PhoneInputFormatter()],
              style: AppText.label.copyWith(fontSize: 15),
              cursorColor: AppColors.orange,
              decoration: InputDecoration(
                hintText: S.phoneHint,
                hintStyle: AppText.label.copyWith(
                  fontSize: 15,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
