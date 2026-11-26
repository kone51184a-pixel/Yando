import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/yando_logo.dart';
import '../../data/providers.dart';

class IntroScreen extends ConsumerWidget {
  const IntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Stack(
        children: [
          // Anneau décoratif en haut à droite
          Positioned(
            top: 80,
            right: -70,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.onNavyFaint, width: 28),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimens.pagePadding,
                        20,
                        AppDimens.pagePadding,
                        20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const YandoLogo(onDark: true),
                          const SizedBox(height: 48),
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: AppColors.orange,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Icon(
                              Icons.near_me_outlined,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 32),
                          Text(S.introEyebrow, style: _eyebrow),
                          const SizedBox(height: 14),
                          Text(S.introTitle, style: AppText.display),
                          const SizedBox(height: 18),
                          Text(S.introSubtitle, style: AppText.bodyOnNavy),
                          const SizedBox(height: 28),
                          Wrap(
                            spacing: 10,
                            children: [
                              for (final c in S.introChips) _Chip(label: c),
                            ],
                          ),
                          const Spacer(),
                          PrimaryButton(
                            label: S.login,
                            onPressed: () => context.push(Routes.phone),
                          ),
                          if (kDebugMode) ...[
                            const SizedBox(height: 12),
                            OutlineButtonX(
                              label: S.accessDemo,
                              onDark: true,
                              // Réservé au développement (kDebugMode) : absent en release.
                              onPressed: () => ref
                                  .read(authRepositoryProvider)
                                  .verifyCode(''),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final _eyebrow = AppText.eyebrow.copyWith(color: AppColors.orangeOnNavy);

class _Chip extends StatelessWidget {
  const _Chip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimens.radiusChip),
        border: Border.all(color: AppColors.onNavyFaint),
      ),
      child: Text(
        label,
        style: AppText.label.copyWith(color: AppColors.onNavyMuted),
      ),
    );
  }
}
