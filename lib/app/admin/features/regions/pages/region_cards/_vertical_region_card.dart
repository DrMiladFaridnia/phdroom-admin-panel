// lib/app/pages/regions/components/region_cards/_vertical_region_card.dart
// کارت مرکز — همان ساختار اصلی (کاور + متا + دو CTA) با ظاهر براق

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smart_admin_app/shared/_host/app/core/helpers/helpers.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/models/center_model.dart';
import 'package:smart_admin_app/shared/_host/app/providers/center_provider.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/cloud_service.dart';
import 'package:smart_admin_app/app/services/services/error_handler.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/toast_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/app/admin/features/regions/pages/components/_center_form_dialog.dart';

class VerticalRegionCard extends StatefulWidget {
  const VerticalRegionCard({
    super.key,
    required this.center,
    required this.regionId,
    required this.regionName,
    this.onTap,
    this.onViewTap,
    this.onModulesTap,
    this.onMenuTap,
    this.onRefresh,
    this.canEdit = false,
    this.canDelete = false,
  });

  final CenterModel center;
  final int regionId;
  final String regionName;
  final void Function()? onTap;
  final void Function()? onViewTap;
  final void Function()? onModulesTap;
  final void Function()? onMenuTap;
  final VoidCallback? onRefresh;
  final bool canEdit;
  final bool canDelete;

  @override
  State<VerticalRegionCard> createState() => _VerticalRegionCardState();
}

class _VerticalRegionCardState extends State<VerticalRegionCard> {
  bool _hover = false;
  final _cloud = CloudService();
  final _errors = ErrorHandler();

  Future<void> _handleEdit() async {
    if (!widget.canEdit) return;
    final result = await showCenterFormDialog(
      context,
      regionId: widget.regionId,
      regionName: widget.regionName,
      center: widget.center,
      onSuccess: widget.onRefresh,
    );
    if (result == true) widget.onRefresh?.call();
  }

  Future<void> _handleDelete() async {
    if (!widget.canDelete) return;
    final confirm = await showAdminConfirm(
      context,
      title: 'حذف مرکز',
      message: 'آیا از حذف مرکز «${widget.center.name}» مطمئن هستید؟',
      confirmLabel: 'حذف',
      danger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirm.confirmed || !mounted) return;
    final centerProvider = context.read<CenterProvider>();
    final result = await _cloud.deleteCenter(
      id: widget.center.id,
      centerId: centerProvider.centerId,
      regionId: centerProvider.regionId,
    );
    if (!mounted) return;
    if (result['success'] == true) {
      ToastService().showSuccess(context, result['message'] ?? 'مرکز حذف شد');
      widget.onRefresh?.call();
    } else {
      _errors.handleError(
        context,
        result['error'],
        fallbackMessage: 'خطا در حذف',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final center = widget.center;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: AdminTokens.animMed,
        transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: context.cardBackground,
          borderRadius: BorderRadius.circular(AdminTokens.radiusLg),
          border: Border.all(
            color: _hover
                ? context.primary.withValues(alpha: 0.35)
                : context.outlineVariant.withValues(alpha: 0.7),
          ),
          boxShadow: _hover
              ? AdminTokens.liftShadow(context, context.primary)
              : AdminTokens.softShadow(context),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            child: LayoutBuilder(
              builder: (context, box) {
                final imageH = box.maxHeight * 0.42;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: imageH,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(
                            color: context.scaffoldBackground,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: center.bestLogoUrl.isNotEmpty
                                  ? AnimageWidget(
                                      imagePath: center.bestLogoUrl,
                                      fit: BoxFit.contain,
                                    )
                                  : Icon(
                                      Icons.business_rounded,
                                      size: 48,
                                      color: context.primary
                                          .withValues(alpha: 0.3),
                                    ),
                            ),
                          ),
                          if (!center.isActive)
                            ColoredBox(
                              color: Colors.black.withValues(alpha: 0.35),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'غیرفعال',
                                    style: AdminText.ts(
                                      12,
                                      FontWeight.w700,
                                      Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          PositionedDirectional(
                            top: 10,
                            start: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: center.isActive
                                    ? context.successContainer
                                    : context.errorContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                center.isActive ? 'فعال' : 'غیرفعال',
                                style: AdminText.ts(
                                  11,
                                  FontWeight.w700,
                                  center.isActive
                                      ? context.success
                                      : context.error,
                                ),
                              ),
                            ),
                          ),
                          if (widget.canEdit || widget.canDelete)
                            PositionedDirectional(
                              top: 4,
                              end: 4,
                              child: _moreButton(context),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              center.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AdminText.ts(
                                15,
                                FontWeight.w800,
                                _hover ? context.primary : context.onSurface,
                              ),
                            ),
                            if (center.description.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                center.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AdminText.ts(
                                  12.5,
                                  FontWeight.w500,
                                  context.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 14,
                                  color: context.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    center.address.isEmpty
                                        ? '—'
                                        : center.address,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AdminText.ts(
                                      12,
                                      FontWeight.w500,
                                      context.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (center.managerName != null &&
                                center.managerName!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.person_outline_rounded,
                                    size: 14,
                                    color: context.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      center.managerName!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AdminText.ts(
                                        12,
                                        FontWeight.w500,
                                        context.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const Spacer(),
                            _cta(
                              label: 'منوهای مرکز',
                              icon: Icons.menu_rounded,
                              color: context.viewColor,
                              onTap: widget.onMenuTap,
                            ),
                            const SizedBox(height: 8),
                            _cta(
                              label: 'امکانات مرکز',
                              icon: Icons.apps_rounded,
                              color: context.appsColor,
                              onTap: widget.onModulesTap,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _cta({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: AdminText.ts(13, FontWeight.w700, Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _moreButton(BuildContext context) {
    return Material(
      color: context.cardBackground.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: PopupMenuButton<String>(
        tooltip: 'عملیات',
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminTokens.radiusSm),
        ),
        icon: Icon(Icons.more_horiz_rounded, color: context.onSurface),
        onSelected: (value) {
          if (value == 'edit') _handleEdit();
          if (value == 'delete') _handleDelete();
        },
        itemBuilder: (context) => [
          if (widget.canEdit)
            PopupMenuItem(
              value: 'edit',
              child: Text(
                'ویرایش',
                style: AdminText.ts(13.5, FontWeight.w600, context.onSurface),
              ),
            ),
          if (widget.canDelete)
            PopupMenuItem(
              value: 'delete',
              child: Text(
                'حذف',
                style: AdminText.ts(13.5, FontWeight.w600, context.error),
              ),
            ),
        ],
      ),
    );
  }
}
