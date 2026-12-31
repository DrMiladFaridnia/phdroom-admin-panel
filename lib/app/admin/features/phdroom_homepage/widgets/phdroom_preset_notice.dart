import 'package:flutter/material.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

/// Product-specific notice using the active admin theme; no plan defaults
/// are applied until the existing action is explicitly pressed.
class PhdRoomPresetNotice extends StatelessWidget {
  const PhdRoomPresetNotice({
    super.key,
    required this.actionKey,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onPressed,
    this.applied = false,
    this.loading = false,
  });
  final Key actionKey;
  final String title, description, actionLabel;
  final VoidCallback? onPressed;
  final bool applied, loading;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final copy = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(color: colors.primary.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(AdminTokens.radiusSm)),
        child: Icon(applied ? Icons.check_rounded : Icons.school_outlined, color: colors.primary),
      ),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: AdminText.ts(AdminText.cardTitle, FontWeight.w800, colors.onSurface)),
        const SizedBox(height: 4),
        Text(description, style: AdminText.ts(AdminText.sectionHelp, FontWeight.w500, colors.onSurfaceVariant)),
      ])),
    ]);
    final action = OutlinedButton.icon(
      key: actionKey, onPressed: loading ? null : onPressed,
      icon: loading ? const SizedBox.square(dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.auto_awesome_outlined, size: 18),
      label: Text(actionLabel),
      style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44),
        shape: const StadiumBorder()),
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: colors.primary.withValues(alpha: .055),
        borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
        border: Border.all(color: colors.primary.withValues(alpha: .16))),
      child: LayoutBuilder(builder: (_, box) {
        if (box.maxWidth < 520) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            copy, const SizedBox(height: 12), action,
          ]);
        }
        return Row(children: [Expanded(child: copy), const SizedBox(width: 12), action]);
      }),
    );
  }
}
