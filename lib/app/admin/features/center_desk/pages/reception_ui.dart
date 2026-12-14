// Shared visual language for reception desk (desktop command center + mobile app).

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';

/// Palette & motion for the reception redesign — forest/teal ops look,
/// not the default purple/cream admin clichés.
abstract final class ReceptionUi {
  static const forest = Color(0xFF0F7A5F);
  static const forestDeep = Color(0xFF0A5C47);
  static const mintWash = Color(0xFFE8F7F1);
  static const sand = Color(0xFFF4A261);
  static const sandWash = Color(0xFFFFF4E8);
  static const sky = Color(0xFF1B8A9E);
  static const skyWash = Color(0xFFE6F6F9);
  static const ink = Color(0xFF102A2A);
  static const mist = Color(0xFFF3F7F5);
  static const line = Color(0xFFD7E5DF);

  static const anim = Duration(milliseconds: 280);
  static const animFast = Duration(milliseconds: 180);

  static List<BoxShadow> softLift([Color? accent]) => [
        BoxShadow(
          color: (accent ?? forest).withValues(alpha: 0.12),
          blurRadius: 24,
          offset: const Offset(0, 10),
          spreadRadius: -6,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  static LinearGradient pageWash() => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0xFFF7FBF9),
          Color(0xFFEEF6F3),
          Color(0xFFF8F5EF),
        ],
        stops: [0, 0.55, 1],
      );

  static LinearGradient heroWash() => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0xFF0F7A5F),
          Color(0xFF147A6E),
          Color(0xFF1B8A9E),
        ],
      );

  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '؟';
    String first(String s) {
      if (s.isEmpty) return '؟';
      return String.fromCharCode(s.runes.first);
    }

    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }
}

class ReceptionSegmentedTabs extends StatelessWidget {
  const ReceptionSegmentedTabs({
    super.key,
    required this.index,
    required this.labels,
    required this.icons,
    required this.onChanged,
    this.dense = false,
  });

  final int index;
  final List<String> labels;
  final List<IconData> icons;
  final ValueChanged<int> onChanged;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    assert(labels.length == icons.length);
    return Container(
      padding: EdgeInsets.all(dense ? 4 : 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(AdminTokens.radiusXl),
        border: Border.all(color: ReceptionUi.line),
        boxShadow: ReceptionUi.softLift(),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: _SegItem(
                label: labels[i],
                icon: icons[i],
                selected: index == i,
                dense: dense,
                onTap: () => onChanged(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _SegItem extends StatelessWidget {
  const _SegItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.dense,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: ReceptionUi.anim,
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        gradient: selected ? ReceptionUi.heroWash() : null,
        color: selected ? null : Colors.transparent,
        borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
        boxShadow: selected ? ReceptionUi.softLift(ReceptionUi.forest) : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: dense ? 8 : 12,
              vertical: dense ? 10 : 12,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: dense ? 16 : 18,
                  color: selected ? Colors.white : ReceptionUi.ink.withValues(alpha: 0.55),
                ),
                SizedBox(width: dense ? 6 : 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminText.ts(
                      dense ? 12 : 13,
                      FontWeight.w800,
                      selected
                          ? Colors.white
                          : ReceptionUi.ink.withValues(alpha: 0.7),
                    ),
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

class ReceptionLaneChip extends StatelessWidget {
  const ReceptionLaneChip({
    super.key,
    required this.label,
    required this.count,
    required this.tone,
    required this.wash,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color tone;
  final Color wash;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: ReceptionUi.anim,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected ? tone : wash,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? tone : tone.withValues(alpha: 0.22),
          width: selected ? 0 : 1,
        ),
        boxShadow: selected ? ReceptionUi.softLift(tone) : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: selected ? Colors.white : tone),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: AdminText.ts(
                    12.5,
                    FontWeight.w800,
                    selected ? Colors.white : ReceptionUi.ink,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.22)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: AdminText.ts(
                      11.5,
                      FontWeight.w800,
                      selected ? Colors.white : tone,
                    ),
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

class ReceptionFlowMeter extends StatelessWidget {
  const ReceptionFlowMeter({
    super.key,
    required this.label,
    required this.count,
    required this.tone,
    required this.wash,
    required this.icon,
    this.onTap,
  });

  final String label;
  final int count;
  final Color tone;
  final Color wash;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Colors.white, wash.withValues(alpha: 0.85)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: tone.withValues(alpha: 0.18)),
              boxShadow: ReceptionUi.softLift(tone),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: tone.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: tone, size: 20),
                    ),
                    const Spacer(),
                    Text(
                      '$count',
                      style: AdminText.ts(28, FontWeight.w900, tone),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  label,
                  style: AdminText.ts(13, FontWeight.w800, ReceptionUi.ink),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (count.clamp(0, 12)) / 12,
                    minHeight: 5,
                    backgroundColor: tone.withValues(alpha: 0.12),
                    color: tone,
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

class ReceptionAvatar extends StatelessWidget {
  const ReceptionAvatar({
    super.key,
    required this.name,
    required this.tone,
    this.size = 42,
  });

  final String name;
  final Color tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tone.withValues(alpha: 0.92),
            Color.lerp(tone, ReceptionUi.ink, 0.25)!,
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.36),
        boxShadow: ReceptionUi.softLift(tone),
      ),
      child: Text(
        ReceptionUi.initials(name),
        style: AdminText.ts(
          size * 0.32,
          FontWeight.w800,
          Colors.white,
        ),
      ),
    );
  }
}

class ReceptionPill extends StatelessWidget {
  const ReceptionPill({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AdminText.ts(11, FontWeight.w700, fg),
      ),
    );
  }
}

class ReceptionEmptyLane extends StatelessWidget {
  const ReceptionEmptyLane({
    super.key,
    required this.message,
    required this.tone,
  });

  final String message;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.inbox_outlined, color: tone, size: 26),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AdminText.ts(13, FontWeight.w600, AdminTokens.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class ReceptionBottomNav extends StatelessWidget {
  const ReceptionBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, IconData, String)>[
      (Icons.today_outlined, Icons.today_rounded, 'امروز'),
      (Icons.queue_outlined, Icons.queue_rounded, 'انتظار'),
      (Icons.monitor_heart_outlined, Icons.monitor_heart, 'تریاژ'),
    ];
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      margin: EdgeInsets.fromLTRB(16, 0, 16, 10 + bottom),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: ReceptionUi.line),
        boxShadow: ReceptionUi.softLift(ReceptionUi.forest),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: _BottomItem(
                icon: index == i ? items[i].$2 : items[i].$1,
                label: items[i].$3,
                selected: index == i,
                onTap: () => onChanged(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedContainer(
          duration: ReceptionUi.anim,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? ReceptionUi.forest.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: ReceptionUi.anim,
                width: selected ? 28 : 0,
                height: 3,
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: ReceptionUi.forest,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Icon(
                icon,
                size: 22,
                color: selected
                    ? ReceptionUi.forest
                    : ReceptionUi.ink.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: AdminText.ts(
                  11,
                  FontWeight.w800,
                  selected
                      ? ReceptionUi.forest
                      : ReceptionUi.ink.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
