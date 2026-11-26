import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/buttons.dart';
import '../../data/providers.dart';

Future<void> showEditNameSheet(BuildContext context, String currentName) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => EditNameSheet(currentName: currentName),
  );
}

/// Feuille du bas : changer le nom (champ `name` de `users/{uid}`, 80 max).
class EditNameSheet extends ConsumerStatefulWidget {
  const EditNameSheet({super.key, required this.currentName});
  final String currentName;

  @override
  ConsumerState<EditNameSheet> createState() => _EditNameSheetState();
}

class _EditNameSheetState extends ConsumerState<EditNameSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.currentName,
  );
  bool _loading = false;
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
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(profileRepositoryProvider).updateName(name);
      ref.invalidate(profileProvider);
      if (mounted) Navigator.of(context).pop();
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
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          24,
          20,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.editNameTitle, style: AppText.titleMedium),
            const SizedBox(height: 18),
            Text(S.nameLabel, style: AppText.label),
            const SizedBox(height: 8),
            Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppDimens.radiusField),
                border: Border.all(color: AppColors.border, width: 1.5),
              ),
              child: TextField(
                controller: _controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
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
                style: AppText.labelMuted.copyWith(color: AppColors.danger),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(label: S.save, loading: _loading, onPressed: _save),
            const SizedBox(height: 10),
            OutlineButtonX(
              label: S.cancel,
              onPressed: _loading ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
