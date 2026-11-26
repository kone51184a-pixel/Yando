import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/async_view.dart';
import '../../core/widgets/yando_logo.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _notifications = true;

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final summary = ref.watch(monthSummaryProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            10,
            AppDimens.pagePadding,
            24,
          ),
          children: [
            Row(
              children: [
                const YandoMark(size: 26),
                const SizedBox(width: 12),
                Text(S.myProfile, style: AppText.heading),
              ],
            ),
            const SizedBox(height: 16),
            AsyncView<UserProfile>(
              value: profile,
              onRetry: () => ref.invalidate(profileProvider),
              builder: (p) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _IdentityCard(profile: p),
                  const SizedBox(height: 22),
                  Text(S.information, style: AppText.eyebrowMuted),
                  const SizedBox(height: 4),
                  _Row(title: S.phone, subtitle: p.maskedPhone, chevron: true),
                  const _Line(),
                  const _Row(
                    title: S.language,
                    subtitle: S.languageFrench,
                    chevron: true,
                  ),
                  const _Line(),
                  _Row(
                    title: S.history,
                    subtitle: summary.hasValue
                        ? S.ridesCount(summary.requireValue.count)
                        : null,
                    chevron: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(S.settings, style: AppText.eyebrowMuted),
            const SizedBox(height: 4),
            _Row(
              title: S.notifications,
              subtitle: S.notificationsHint,
              trailing: Switch(
                value: _notifications,
                onChanged: (v) => setState(() => _notifications = v),
                thumbColor: const WidgetStatePropertyAll(Colors.white),
                activeTrackColor: AppColors.orange,
                inactiveTrackColor: AppColors.border,
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
              ),
            ),
            const _Line(),
            _Row(
              title: S.security,
              chevron: true,
              onTap: () => context.push(Routes.security),
            ),
            const _Line(),
            const SizedBox(height: 22),
            SizedBox(
              height: AppDimens.buttonHeight,
              child: OutlinedButton(
                onPressed: () => ref.read(authRepositoryProvider).signOut(),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radiusButton),
                  ),
                ),
                child: Text(
                  S.logout,
                  style: AppText.buttonDark.copyWith(color: AppColors.danger),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.profile});
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.chip,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.navy,
              shape: BoxShape.circle,
            ),
            child: Text(
              profile.initials,
              style: AppText.button.copyWith(fontSize: 17),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              profile.shortName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.heading.copyWith(fontSize: 18),
            ),
          ),
          // Pas d'écran de modification dans les maquettes pour l'instant.
          TextButton(
            onPressed: () {},
            child: Text(
              S.edit,
              style: AppText.label.copyWith(color: AppColors.orange),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    this.subtitle,
    this.chevron = false,
    this.trailing,
    this.onTap,
  });
  final String title;
  final String? subtitle;
  final bool chevron;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.heading.copyWith(fontSize: 15)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(subtitle!, style: AppText.small),
                  ],
                ],
              ),
            ),
            if (chevron)
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textPrimary,
              ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, thickness: 1, color: AppColors.chip);
}
