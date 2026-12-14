// ویرایشگر بصری قطعات بازی — الهام از خود بازی، نه فرم خشک.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/games/pages/game_fx.dart';
import 'package:smart_admin_app/shared/games/pages/dice_square/dice_board_layout.dart';
import 'package:smart_admin_app/shared/wheel/pages/wheel_appearance.dart';

typedef OpenPieceFn = Future<void> Function({
  GamePrizeSlotModel? slot,
  int? index,
  String? cellType,
});

/// صفحهٔ دوم مدیریت بازی: زمین/کارت/صندوق/ماشین به‌جای لیست خشک.
class GameVisualSlotsEditor extends StatelessWidget {
  const GameVisualSlotsEditor({
    super.key,
    required this.game,
    required this.slots,
    required this.onOpen,
    this.onDiceSide,
    this.onAdd,
  });

  final GameModel game;
  final List<GamePrizeSlotModel> slots;
  final OpenPieceFn onOpen;
  final Future<void> Function(int side)? onDiceSide;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final editor = switch (game.gameType) {
      GameTypes.dice => _DiceBoardEditor(
          game: game,
          slots: slots,
          onOpen: onOpen,
          onSide: onDiceSide,
        ),
      GameTypes.nine => _NineCardsEditor(slots: slots, onOpen: onOpen),
      GameTypes.mystery => _MysteryBoxesEditor(
          slots: slots,
          onOpen: onOpen,
          onAdd: onAdd,
        ),
      GameTypes.slot => _SlotMachineEditor(
          slots: slots,
          onOpen: onOpen,
          onAdd: onAdd,
        ),
      _ => _GenericPiecesEditor(
          gameType: game.gameType,
          slots: slots,
          onOpen: onOpen,
          onAdd: onAdd,
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PiecesHealthBar(slots: slots),
        const SizedBox(height: 12),
        editor,
      ],
    );
  }
}

/// خلاصهٔ وزن/موجودی قطعات — قبل از انتشار خطاهای واضح را نشان می‌دهد.
class _PiecesHealthBar extends StatelessWidget {
  const _PiecesHealthBar({required this.slots});

  final List<GamePrizeSlotModel> slots;

  @override
  Widget build(BuildContext context) {
    final active = slots.where((s) => s.isActive).toList();
    final totalWeight = active.fold<int>(0, (s, e) => s + e.weight);
    final noPrize = active.where((s) {
      final t = s.rewardType.toUpperCase();
      return t.isEmpty || t == 'NOTHING';
    }).length;
    final exhausted = active.where((s) {
      final max = s.maxWins;
      if (max == null) return false;
      return s.currentWins >= max;
    }).length;
    final issues = <String>[];
    if (active.isEmpty) {
      issues.add('هنوز قطعه‌ای تعریف نشده است');
    } else if (totalWeight <= 0) {
      issues.add('جمع وزن احتمال صفر است — بازی برنده انتخاب نمی‌کند');
    }
    if (exhausted > 0) {
      issues.add('${NumberHelper.toPersian(exhausted)} قطعه موجودی‌شان تمام شده');
    }

    final tone = issues.isEmpty ? context.success : context.warning;
    final bg = tone.withValues(alpha: 0.1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tone.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                issues.isEmpty
                    ? Icons.verified_outlined
                    : Icons.warning_amber_rounded,
                size: 18,
                color: tone,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  issues.isEmpty
                      ? 'تنظیمات قطعات سالم به نظر می‌رسد'
                      : issues.join(' · '),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: context.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'قطعات فعال: ${NumberHelper.toPersian(active.length)} · '
            'جمع وزن: ${NumberHelper.toPersian(totalWeight)} · '
            'بدون جایزه: ${NumberHelper.toPersian(noPrize)}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: context.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

GamePrizeSlotModel? _byIndex(List<GamePrizeSlotModel> slots, int index) {
  for (final s in slots) {
    if (s.slotIndex == index) return s;
  }
  return null;
}

Color _slotColor(GamePrizeSlotModel? s, int fallbackIndex) {
  final c = segmentColorOrNull(s?.color ?? '');
  if (c != null) return c;
  return kSegmentFallbackColors[fallbackIndex % kSegmentFallbackColors.length];
}

IconData _slotIcon(GamePrizeSlotModel? s, IconData fallback) {
  if (s == null) return fallback;
  return segmentIconFor(
    s.icon.isNotEmpty ? s.icon : s.symbolKey,
    fallback: fallback,
  );
}

// =============================================================================
// مسیر و تاس

class _DiceBoardEditor extends StatelessWidget {
  const _DiceBoardEditor({
    required this.game,
    required this.slots,
    required this.onOpen,
    this.onSide,
  });

  final GameModel game;
  final List<GamePrizeSlotModel> slots;
  final OpenPieceFn onOpen;
  final Future<void> Function(int side)? onSide;

  int get _side {
    final v = ruleInt(game.rules, 'cells_per_side') ?? 6;
    return v.clamp(3, 10);
  }

  int get _count => 4 * (_side - 1);

  @override
  Widget build(BuildContext context) {
    final accent = gameTypeColor(context, GameTypes.dice);
    final side = _side;
    final count = _count;
    final defined = slots.where((s) => s.slotIndex != null).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EditorHint(
          accent: accent,
          icon: Icons.casino_rounded,
          title: 'زمین بازی را ببینید و روی خانه‌ها کلیک کنید',
          body:
              'اندازه را کم/زیاد کنید؛ هر خانه را بزنید تا نوع و جایزه‌اش را تعیین کنید.',
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Text(
              'اندازه زمین',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: context.onSurface,
              ),
            ),
            const Spacer(),
            _SizeBtn(
              icon: Icons.remove_rounded,
              enabled: side > 3 && onSide != null,
              onTap: () => onSide?.call(side - 1),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                '${NumberHelper.toPersian(side)} × ${NumberHelper.toPersian(side)}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: accent,
                ),
              ),
            ),
            _SizeBtn(
              icon: Icons.add_rounded,
              enabled: side < 10 && onSide != null,
              onTap: () => onSide?.call(side + 1),
            ),
            const SizedBox(width: 12),
            Text(
              '${NumberHelper.toPersian(defined)} از ${NumberHelper.toPersian(count)} خانه',
              style: TextStyle(
                fontSize: 12,
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, box) {
                  final layout = DiceBoardLayout(
                    cellsPerSide: side,
                    cellCount: count,
                  );
                  final size = Size(box.maxWidth, box.maxHeight);
                  final tile = math.min(size.width, size.height) /
                      (side + 0.8);
                  return Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withValues(alpha: 0.12),
                          context.surfaceContainerLow,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.35),
                        width: 2,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Icon(
                            Icons.casino_outlined,
                            size: tile * 1.6,
                            color: accent.withValues(alpha: 0.2),
                          ),
                        ),
                        for (var i = 0; i < count; i++)
                          _DiceCellChip(
                            index: i,
                            slot: _byIndex(slots, i),
                            offset: layout.projectFlat(
                              layout.unitPos(i),
                              size,
                              tile * 0.55,
                            ),
                            size: tile * 0.92,
                            onTap: () => onOpen(
                              slot: _byIndex(slots, i),
                              index: i,
                              cellType: _byIndex(slots, i)?.cellType.isNotEmpty ==
                                      true
                                  ? null
                                  : 'PRIZE',
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DiceCellChip extends StatelessWidget {
  const _DiceCellChip({
    required this.index,
    required this.slot,
    required this.offset,
    required this.size,
    required this.onTap,
  });

  final int index;
  final GamePrizeSlotModel? slot;
  final Offset offset;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final defined = slot != null;
    final color = defined
        ? _slotColor(slot, index)
        : context.outlineVariant.withValues(alpha: 0.55);
    final icon = defined
        ? _slotIcon(slot, Icons.home_outlined)
        : Icons.add_rounded;
    return Positioned(
      left: offset.dx - size / 2,
      top: offset.dy - size / 2,
      width: size,
      height: size,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Ink(
            decoration: BoxDecoration(
              color: defined ? color : context.cardBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: defined ? color : context.outlineVariant,
                width: 1.6,
              ),
              boxShadow: defined
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: size * 0.34,
                  color: defined ? Colors.white : context.onSurfaceVariant,
                ),
                if (size > 36)
                  Text(
                    defined
                        ? (slot!.title.isEmpty
                            ? NumberHelper.toPersian(index + 1)
                            : slot!.title)
                        : NumberHelper.toPersian(index + 1),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: math.max(9, size * 0.16),
                      fontWeight: FontWeight.w800,
                      color: defined ? Colors.white : context.onSurfaceVariant,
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

// =============================================================================
// نه کارت

class _NineCardsEditor extends StatelessWidget {
  const _NineCardsEditor({required this.slots, required this.onOpen});

  final List<GamePrizeSlotModel> slots;
  final OpenPieceFn onOpen;

  @override
  Widget build(BuildContext context) {
    final accent = gameTypeColor(context, GameTypes.nine);
    return LayoutBuilder(
      builder: (context, box) {
        final gridW = math.min(420.0, box.maxWidth);
        // ارتفاع هر کارت از عرض ستون؛ اگر جا کم بود اسکرول فعال است.
        final cellW = (gridW - 24) / 3;
        final cellH = cellW / 0.72;
        final gridH = cellH * 3 + 24;
        return SingleChildScrollView(
          primary: false,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _EditorHint(
                accent: accent,
                icon: Icons.grid_view_rounded,
                title: '۹ کارت مثل صفحهٔ بازی',
                body: 'روی هر کارت بزنید تا روی کارت و جایش را تعریف کنید.',
              ),
              const SizedBox(height: 12),
              Center(
                child: SizedBox(
                  width: gridW,
                  height: gridH,
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: 9,
                    itemBuilder: (context, i) {
                      final slot = _byIndex(slots, i) ??
                          (i < slots.length ? slots[i] : null);
                      return _CardFace(
                        index: i,
                        slot: slot,
                        onTap: () => onOpen(slot: slot, index: i),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({
    required this.index,
    required this.slot,
    required this.onTap,
  });

  final int index;
  final GamePrizeSlotModel? slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final defined = slot != null;
    final color = _slotColor(slot, index);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: defined
                  ? [color, Color.lerp(color, Colors.black, 0.22)!]
                  : [
                      context.surfaceContainerLow,
                      context.cardBackground,
                    ],
            ),
            border: Border.all(
              color: defined
                  ? Colors.white.withValues(alpha: 0.35)
                  : context.outlineVariant,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: (defined ? color : context.outlineVariant)
                    .withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                defined
                    ? _slotIcon(slot, Icons.style_rounded)
                    : Icons.add_rounded,
                size: 32,
                color: defined ? Colors.white : context.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  defined
                      ? (slot!.title.isEmpty ? 'کارت ${NumberHelper.toPersian(index + 1)}' : slot!.title)
                      : 'تعریف کارت',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: defined ? Colors.white : context.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// صندوق شانسی

class _MysteryBoxesEditor extends StatelessWidget {
  const _MysteryBoxesEditor({
    required this.slots,
    required this.onOpen,
    this.onAdd,
  });

  final List<GamePrizeSlotModel> slots;
  final OpenPieceFn onOpen;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final accent = gameTypeColor(context, GameTypes.mystery);
    final ordered = [...slots]
      ..sort((a, b) => (a.slotIndex ?? a.id).compareTo(b.slotIndex ?? b.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EditorHint(
          accent: accent,
          icon: Icons.inventory_2_rounded,
          title: 'صندوق‌ها را مثل بازی بچینید',
          body: 'روی صندوق بزنید تا جایش را عوض کنید؛ یا صندوق جدید اضافه کنید.',
        ),
        const SizedBox(height: 10),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: KitPrimaryButton(
            label: 'افزودن صندوق',
            icon: Icons.add_rounded,
            onPressed: onAdd,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ordered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inventory_2_outlined,
                          size: 56, color: accent),
                      const SizedBox(height: 10),
                      Text(
                        'هنوز صندوقی نیست',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: context.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      KitPrimaryButton(
                        label: 'اولین صندوق',
                        onPressed: onAdd,
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: ordered.length,
                  itemBuilder: (context, i) {
                    final s = ordered[i];
                    return _ChestTile(
                      slot: s,
                      index: i,
                      onTap: () => onOpen(slot: s, index: s.slotIndex ?? i),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ChestTile extends StatelessWidget {
  const _ChestTile({
    required this.slot,
    required this.index,
    required this.onTap,
  });

  final GamePrizeSlotModel slot;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _slotColor(slot, index);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(color, Colors.white, 0.2)!,
                color,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 54,
                height: 18,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Icon(
                    _slotIcon(slot, Icons.inventory_2_rounded),
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                child: Text(
                  slot.title.isEmpty
                      ? 'صندوق ${NumberHelper.toPersian(index + 1)}'
                      : slot.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// ماشین شانس

class _SlotMachineEditor extends StatelessWidget {
  const _SlotMachineEditor({
    required this.slots,
    required this.onOpen,
    this.onAdd,
  });

  final List<GamePrizeSlotModel> slots;
  final OpenPieceFn onOpen;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final accent = gameTypeColor(context, GameTypes.slot);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EditorHint(
          accent: accent,
          icon: Icons.view_week_rounded,
          title: 'ماشین شانس را ببینید',
          body:
              'نمادهای داخل سه حلقه همین‌جا هستند؛ روی نماد بزنید یا نماد جدید اضافه کنید.',
        ),
        const SizedBox(height: 10),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: KitPrimaryButton(
            label: 'نماد جدید',
            icon: Icons.add_rounded,
            onPressed: onAdd,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: _MachinePreview(
                  slots: slots,
                  accent: accent,
                  onOpen: onOpen,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 4,
                child: slots.isEmpty
                    ? Center(
                        child: Text(
                          'هنوز نمادی نیست — اول یکی اضافه کنید.',
                          style: TextStyle(color: context.onSurfaceVariant),
                        ),
                      )
                    : ListView.separated(
                        itemCount: slots.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final s = slots[i];
                          final color = _slotColor(s, i);
                          return ListTile(
                            onTap: () => onOpen(slot: s),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: color.withValues(alpha: 0.4),
                              ),
                            ),
                            tileColor: color.withValues(alpha: 0.1),
                            leading: CircleAvatar(
                              backgroundColor: color,
                              child: Icon(
                                _slotIcon(s, Icons.stars_rounded),
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                            title: Text(
                              s.title.isEmpty ? 'نماد ${NumberHelper.toPersian(i + 1)}' : s.title,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: Text(
                              s.isWinningCombo ? 'ترکیب برنده' : (s.rewardType),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: context.onSurfaceVariant,
                              ),
                            ),
                            trailing: Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: context.onSurfaceVariant,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MachinePreview extends StatelessWidget {
  const _MachinePreview({
    required this.slots,
    required this.accent,
    required this.onOpen,
  });

  final List<GamePrizeSlotModel> slots;
  final Color accent;
  final OpenPieceFn onOpen;

  @override
  Widget build(BuildContext context) {
    final reels = List.generate(3, (r) {
      if (slots.isEmpty) return <GamePrizeSlotModel>[];
      return [
        for (var i = r; i < slots.length; i += 3) slots[i],
      ];
    });
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.22),
            Color.lerp(accent, Colors.black, 0.35)!,
          ],
        ),
        border: Border.all(color: accent, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'ماشین شانس',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.95),
              fontWeight: FontWeight.w900,
              fontSize: 15,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  for (var r = 0; r < 3; r++) ...[
                    if (r > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _ReelColumn(
                        symbols: reels[r],
                        onOpen: onOpen,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 10,
            decoration: BoxDecoration(
              color: context.warning,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReelColumn extends StatelessWidget {
  const _ReelColumn({required this.symbols, required this.onOpen});

  final List<GamePrizeSlotModel> symbols;
  final OpenPieceFn onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBackground.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
      ),
      child: symbols.isEmpty
          ? Center(
              child: Icon(
                Icons.more_vert_rounded,
                color: context.onSurfaceVariant,
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: symbols.length,
              itemBuilder: (context, i) {
                final s = symbols[i];
                final color = _slotColor(s, i);
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: InkWell(
                    onTap: () => onOpen(slot: s),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: color.withValues(alpha: 0.45)),
                      ),
                      child: Icon(
                        _slotIcon(s, Icons.stars_rounded),
                        color: color,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// =============================================================================
// عمومی

class _GenericPiecesEditor extends StatelessWidget {
  const _GenericPiecesEditor({
    required this.gameType,
    required this.slots,
    required this.onOpen,
    this.onAdd,
  });

  final String gameType;
  final List<GamePrizeSlotModel> slots;
  final OpenPieceFn onOpen;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final accent = gameTypeColor(context, gameType);
    return Column(
      children: [
        _EditorHint(
          accent: accent,
          icon: gameTypeIcon(gameType),
          title: 'گزینه‌های جایزه',
          body: 'روی هر گزینه بزنید تا ظاهر و جایش را تنظیم کنید.',
        ),
        const SizedBox(height: 10),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: KitPrimaryButton(
            label: 'افزودن',
            icon: Icons.add_rounded,
            onPressed: onAdd,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.2,
            ),
            itemCount: slots.length,
            itemBuilder: (context, i) {
              final s = slots[i];
              final color = _slotColor(s, i);
              return ListTile(
                onTap: () => onOpen(slot: s),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: color.withValues(alpha: 0.4)),
                ),
                tileColor: color.withValues(alpha: 0.1),
                leading: CircleAvatar(
                  backgroundColor: color,
                  child: Icon(
                    _slotIcon(s, gameTypeIcon(gameType)),
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                title: Text(
                  s.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// =============================================================================

class _EditorHint extends StatelessWidget {
  const _EditorHint({
    required this.accent,
    required this.icon,
    required this.title,
    required this.body,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 12.2,
                    color: context.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SizeBtn extends StatelessWidget {
  const _SizeBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled
          ? context.primary.withValues(alpha: 0.12)
          : context.surfaceContainerLow,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            icon,
            size: 20,
            color: enabled ? context.primary : context.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
