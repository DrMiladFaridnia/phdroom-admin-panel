// // lib/app/widgets/menu_card_widget.dart
// import 'package:flutter/material.dart';
// import '../../../core/color_generator.dart';
// import '../../../core/helpers/icon_mapper.dart';
// import '../../../core/theme/theme.dart';
// import '../../../core/utils/number_helper.dart';

// class MenuCardWidget extends StatefulWidget {
//   const MenuCardWidget({
//     super.key,
//     required this.title,
//     required this.url,
//     required this.icon,
//     required this.order,
//     required this.isActive,
//     required this.parentTitle,
//     required this.color,
//     required this.darkColor,
//     required this.onEdit,
//     required this.onDelete,
//     this.isDeleting = false,
//     this.isEditingOrder = false,
//     this.orderController,
//     this.onSaveOrder,
//     this.onCancelEditOrder,
//     this.onStartEditOrder,
//   });

//   final String title;
//   final String url;
//   final String? icon;
//   final int order;
//   final bool isActive;
//   final String? parentTitle;
//   final Color color;
//   final Color darkColor;
//   final VoidCallback onEdit;
//   final VoidCallback onDelete;
//   final bool isDeleting;
//   final bool isEditingOrder;
//   final TextEditingController? orderController;
//   final VoidCallback? onSaveOrder;
//   final VoidCallback? onCancelEditOrder;
//   final VoidCallback? onStartEditOrder;

//   @override
//   State<MenuCardWidget> createState() => _MenuCardWidgetState();
// }

// class _MenuCardWidgetState extends State<MenuCardWidget> {
//   bool _isHoveringEdit = false;

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final textTheme = theme.textTheme;
//     final iconData = IconMapper.getIcon(widget.icon);
//     final isUrlHash = widget.url == '#';
//     final isInactive = !widget.isActive;
//     final opacity = isInactive ? 0.6 : 1.0;
//     final colorOpacity = isInactive ? 0.15 : 0.3;
//     final darkColorOpacity = isInactive ? 0.4 : 0.7;

//     return Opacity(
//       opacity: opacity,
//       child: Container(
//         margin: const EdgeInsets.symmetric(vertical: 8),
//         decoration: BoxDecoration(
//           color: widget.color.withOpacity(colorOpacity),
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(
//             color: widget.color.withOpacity(isInactive ? 0.2 : 0.5),
//             width: 1,
//           ),
//           boxShadow: [
//             BoxShadow(
//               color: widget.color.withOpacity(isInactive ? 0.05 : 0.1),
//               blurRadius: 8,
//               offset: const Offset(0, 2),
//             ),
//           ],
//         ),
//         child: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // ===== Header: Icon + Order + Title + Parent Label =====
//               Row(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Icon Container
//                   Container(
//                     width: 48,
//                     height: 48,
//                     decoration: BoxDecoration(
//                       color: widget.darkColor.withOpacity(0.15),
//                       borderRadius: BorderRadius.circular(12),
//                     ),
//                     child: iconData != null
//                         ? Icon(iconData, color: widget.darkColor, size: 24)
//                         : Icon(Icons.menu, color: widget.darkColor, size: 24),
//                   ),
//                   const SizedBox(width: 12),

//                   // Title & Info
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         // Row: Order + Title + Parent Label (در یک ردیف)
//                         Row(
//                           children: [
//                             // Order Number
//                             _buildOrderBadge(context, textTheme),
//                             const SizedBox(width: 8),

//                             // Title
//                             Expanded(
//                               child: Text(
//                                 widget.title,
//                                 style: textTheme.titleMedium?.copyWith(
//                                   fontWeight: FontWeight.w600,
//                                   color: widget.darkColor,
//                                 ),
//                                 maxLines: 1,
//                                 overflow: TextOverflow.ellipsis,
//                               ),
//                             ),

//                             // ✅ Parent Label (همانجایی که بود - در انتهای ردیف)
//                             if (isUrlHash)
//                               Container(
//                                 margin: const EdgeInsets.only(left: 8),
//                                 padding: const EdgeInsets.symmetric(
//                                   horizontal: 8,
//                                   vertical: 2,
//                                 ),
//                                 decoration: BoxDecoration(
//                                   color: widget.darkColor.withOpacity(0.1),
//                                   borderRadius: BorderRadius.circular(4),
//                                 ),
//                                 child: Text(
//                                   'والد',
//                                   style: textTheme.labelSmall?.copyWith(
//                                     color: widget.darkColor,
//                                     fontWeight: FontWeight.w600,
//                                   ),
//                                 ),
//                               ),

//                             // ✅ Parent Title (همراه با لیبل والد در انتهای ردیف)
//                             if (!isUrlHash)
//                               Flexible(
//                                 child: Container(
//                                   margin: const EdgeInsets.only(left: 8),
//                                   padding: const EdgeInsets.symmetric(
//                                     horizontal: 8,
//                                     vertical: 2,
//                                   ),
//                                   decoration: BoxDecoration(
//                                     color: widget.darkColor.withOpacity(0.08),
//                                     borderRadius: BorderRadius.circular(4),
//                                   ),
//                                   child: Text(
//                                     'والد: ${widget.parentTitle ?? 'ریشه'}',
//                                     style: textTheme.labelSmall?.copyWith(
//                                       color: widget.darkColor.withOpacity(
//                                         darkColorOpacity,
//                                       ),
//                                       fontWeight: FontWeight.w500,
//                                     ),
//                                     maxLines: 1,
//                                     overflow: TextOverflow.ellipsis,
//                                   ),
//                                 ),
//                               ),
//                           ],
//                         ),

//                         // URL / Path (زیر عنوان)
//                         if (widget.url.isNotEmpty) ...[
//                           const SizedBox(height: 4),
//                           Text(
//                             widget.url,
//                             style: textTheme.bodySmall?.copyWith(
//                               color: widget.darkColor.withOpacity(
//                                 darkColorOpacity,
//                               ),
//                               fontFamily: 'monospace',
//                             ),
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                           ),
//                         ],
//                       ],
//                     ),
//                   ),
//                 ],
//               ),

//               const SizedBox(height: 16),

//               // ===== Action Buttons =====
//               Row(
//                 children: [
//                   // Edit Button
//                   Expanded(
//                     child: MouseRegion(
//                       onEnter: (_) => setState(() => _isHoveringEdit = true),
//                       onExit: (_) => setState(() => _isHoveringEdit = false),
//                       child: _buildEditButton(context),
//                     ),
//                   ),
//                   const SizedBox(width: 8),

//                   // Delete Button
//                   Expanded(child: _buildDeleteButton(context)),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // 📌 Order Badge (با قابلیت ویرایش با دابل کلیک)
//   // ============================================================
//   Widget _buildOrderBadge(BuildContext context, TextTheme textTheme) {
//     final isInactive = !widget.isActive;
//     final darkColorOpacity = isInactive ? 0.4 : 0.7;

//     if (widget.isEditingOrder && widget.orderController != null) {
//       return _buildOrderEditor(context, textTheme);
//     }

//     return GestureDetector(
//       onDoubleTap: widget.onStartEditOrder,
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//         decoration: BoxDecoration(
//           color: widget.darkColor.withOpacity(0.1),
//           borderRadius: BorderRadius.circular(4),
//           border: Border.all(
//             color: widget.darkColor.withOpacity(0.2),
//             width: 0.5,
//           ),
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(
//               Icons.format_list_numbered,
//               size: 14,
//               color: widget.darkColor.withOpacity(darkColorOpacity),
//             ),
//             const SizedBox(width: 2),
//             Text(
//               widget.order.toPersian,
//               style: textTheme.bodySmall?.copyWith(
//                 fontWeight: FontWeight.w600,
//                 color: widget.darkColor.withOpacity(darkColorOpacity),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // 📌 Order Editor (حالت ویرایش ترتیب)
//   // ============================================================
//   Widget _buildOrderEditor(BuildContext context, TextTheme textTheme) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         SizedBox(
//           width: 60,
//           child: TextField(
//             controller: widget.orderController,
//             keyboardType: TextInputType.number,
//             autofocus: true,
//             style: textTheme.bodySmall?.copyWith(
//               color: widget.darkColor,
//               fontWeight: FontWeight.w600,
//             ),
//             decoration: InputDecoration(
//               isDense: true,
//               contentPadding: const EdgeInsets.symmetric(
//                 horizontal: 4,
//                 vertical: 2,
//               ),
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(4),
//                 borderSide: BorderSide(color: widget.darkColor, width: 1.5),
//               ),
//               enabledBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(4),
//                 borderSide: BorderSide(color: widget.darkColor, width: 1.5),
//               ),
//               focusedBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(4),
//                 borderSide: BorderSide(color: widget.darkColor, width: 2),
//               ),
//             ),
//             onSubmitted: (_) => widget.onSaveOrder?.call(),
//           ),
//         ),
//         const SizedBox(width: 4),
//         InkWell(
//           onTap: widget.onSaveOrder,
//           child: Icon(
//             Icons.check_circle_rounded,
//             size: 20,
//             color: Colors.green,
//           ),
//         ),
//         InkWell(
//           onTap: widget.onCancelEditOrder,
//           child: Icon(Icons.cancel_rounded, size: 20, color: Colors.red),
//         ),
//       ],
//     );
//   }

//   // ============================================================
//   // 📌 Edit Button با حالت هاور
//   // ============================================================
//   Widget _buildEditButton(BuildContext context) {
//     final baseColor = _isHoveringEdit ? Colors.white : widget.darkColor;
//     final textColor = _isHoveringEdit ? widget.darkColor : Colors.white;
//     final borderColor = _isHoveringEdit ? widget.darkColor : Colors.transparent;

//     return SizedBox(
//       height: 40,
//       child: ElevatedButton.icon(
//         onPressed: widget.onEdit,
//         icon: Icon(Icons.edit_rounded, size: 18, color: textColor),
//         label: Text(
//           'ویرایش',
//           style: TextStyle(
//             color: textColor,
//             fontSize: 13,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//         style: ElevatedButton.styleFrom(
//           backgroundColor: baseColor,
//           foregroundColor: textColor,
//           elevation: 0,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(8),
//             side: BorderSide(
//               color: borderColor,
//               width: _isHoveringEdit ? 1.5 : 0,
//             ),
//           ),
//           padding: const EdgeInsets.symmetric(horizontal: 12),
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // 📌 Delete Button (بدون تغییر)
//   // ============================================================
//   Widget _buildDeleteButton(BuildContext context) {
//     return SizedBox(
//       height: 40,
//       child: ElevatedButton.icon(
//         onPressed: widget.isDeleting ? null : widget.onDelete,
//         icon: widget.isDeleting
//             ? SizedBox(
//                 width: 16,
//                 height: 16,
//                 child: CircularProgressIndicator(
//                   strokeWidth: 2,
//                   color: Colors.red,
//                 ),
//               )
//             : Icon(Icons.delete_rounded, size: 18, color: Colors.red),
//         label: Text(
//           'حذف',
//           style: TextStyle(
//             color: Colors.red,
//             fontSize: 13,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//         style: ElevatedButton.styleFrom(
//           backgroundColor: Colors.red.withOpacity(0.1),
//           elevation: 0,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(8),
//             side: BorderSide(color: Colors.red.withOpacity(0.3), width: 1),
//           ),
//           padding: const EdgeInsets.symmetric(horizontal: 12),
//         ),
//       ),
//     );
//   }
// }

// lib/app/widgets/menu_card_widget.dart
import 'package:flutter/material.dart';
import 'package:smart_admin_app/app/core/color_generator.dart';
import 'package:smart_admin_app/app/core/helpers/icon_mapper.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/number_helper.dart';

class MenuCardWidget extends StatefulWidget {
  const MenuCardWidget({
    super.key,
    required this.title,
    required this.url,
    required this.icon,
    required this.order,
    required this.isActive,
    required this.parentTitle,
    required this.color,
    required this.darkColor,
    required this.onEdit,
    required this.onDelete,
    this.isDeleting = false,
    this.isEditingOrder = false,
    this.orderController,
    this.onSaveOrder,
    this.onCancelEditOrder,
    this.onStartEditOrder,
  });

  final String title;
  final String url;
  final String? icon;
  final int order;
  final bool isActive;
  final String? parentTitle;
  final Color color;
  final Color darkColor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isDeleting;
  final bool isEditingOrder;
  final TextEditingController? orderController;
  final VoidCallback? onSaveOrder;
  final VoidCallback? onCancelEditOrder;
  final VoidCallback? onStartEditOrder;

  @override
  State<MenuCardWidget> createState() => _MenuCardWidgetState();
}

class _MenuCardWidgetState extends State<MenuCardWidget> {
  bool _isHoveringEdit = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final iconData = IconMapper.getIcon(widget.icon);
    final isUrlHash = widget.url == '#';
    final isInactive = !widget.isActive;
    final opacity = isInactive ? 0.6 : 1.0;
    final colorOpacity = isInactive ? 0.15 : 0.3;
    final darkColorOpacity = isInactive ? 0.4 : 0.7;

    return Opacity(
      opacity: opacity,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: widget.color.withOpacity(colorOpacity),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: widget.color.withOpacity(isInactive ? 0.2 : 0.5),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.color.withOpacity(isInactive ? 0.05 : 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== Header: Icon + Order + Title + Parent Label =====
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon Container
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: widget.darkColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: iconData != null
                        ? Icon(iconData, color: widget.darkColor, size: 24)
                        : Icon(Icons.menu, color: widget.darkColor, size: 24),
                  ),
                  const SizedBox(width: 12),

                  // Title & Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Row: Order + Title + Parent Label (در یک ردیف)
                        Row(
                          children: [
                            // Order Number
                            _buildOrderBadge(context, textTheme),
                            const SizedBox(width: 8),

                            // Title
                            Expanded(
                              child: Text(
                                widget.title,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: widget.darkColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),

                            // ✅ Parent Label (همانجایی که بود - در انتهای ردیف)
                            if (isUrlHash)
                              Container(
                                margin: const EdgeInsets.only(left: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: widget.darkColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'والد',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: widget.darkColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),

                            // ✅ Parent Title (همراه با لیبل والد در انتهای ردیف)
                            if (!isUrlHash)
                              Flexible(
                                child: Container(
                                  margin: const EdgeInsets.only(left: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: widget.darkColor.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'والد: ${widget.parentTitle ?? 'ریشه'}',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: widget.darkColor.withOpacity(
                                        darkColorOpacity,
                                      ),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                          ],
                        ),

                        // URL / Path (زیر عنوان)
                        if (widget.url.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.url,
                            style: textTheme.bodySmall?.copyWith(
                              color: widget.darkColor.withOpacity(
                                darkColorOpacity,
                              ),
                              fontFamily: 'monospace',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ===== Action Buttons =====
              Row(
                children: [
                  // Edit Button
                  Expanded(
                    child: MouseRegion(
                      onEnter: (_) => setState(() => _isHoveringEdit = true),
                      onExit: (_) => setState(() => _isHoveringEdit = false),
                      child: _buildEditButton(context),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Delete Button
                  Expanded(child: _buildDeleteButton(context)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // 📌 Order Badge (با قابلیت ویرایش با دابل کلیک)
  // ============================================================
  Widget _buildOrderBadge(BuildContext context, TextTheme textTheme) {
    final isInactive = !widget.isActive;
    final darkColorOpacity = isInactive ? 0.4 : 0.7;

    if (widget.isEditingOrder && widget.orderController != null) {
      return _buildOrderEditor(context, textTheme);
    }

    return GestureDetector(
      onDoubleTap: widget.onStartEditOrder,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: widget.darkColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: widget.darkColor.withOpacity(0.2),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.format_list_numbered,
              size: 14,
              color: widget.darkColor.withOpacity(darkColorOpacity),
            ),
            const SizedBox(width: 2),
            Text(
              widget.order.toPersian,
              style: textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: widget.darkColor.withOpacity(darkColorOpacity),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 📌 Order Editor (حالت ویرایش ترتیب)
  // ============================================================
  Widget _buildOrderEditor(BuildContext context, TextTheme textTheme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 60,
          child: TextField(
            controller: widget.orderController,
            keyboardType: TextInputType.number,
            autofocus: true,
            style: textTheme.bodySmall?.copyWith(
              color: widget.darkColor,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 2,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: widget.darkColor, width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: widget.darkColor, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide(color: widget.darkColor, width: 2),
              ),
            ),
            onSubmitted: (_) => widget.onSaveOrder?.call(),
          ),
        ),
        const SizedBox(width: 4),
        InkWell(
          onTap: widget.onSaveOrder,
          child: Icon(
            Icons.check_circle_rounded,
            size: 20,
            color: Colors.green,
          ),
        ),
        InkWell(
          onTap: widget.onCancelEditOrder,
          child: Icon(Icons.cancel_rounded, size: 20, color: Colors.red),
        ),
      ],
    );
  }

  // ============================================================
  // 📌 Edit Button با حالت هاور
  // ============================================================
  Widget _buildEditButton(BuildContext context) {
    final baseColor = _isHoveringEdit ? Colors.white : widget.darkColor;
    final textColor = _isHoveringEdit ? widget.darkColor : Colors.white;
    final borderColor = _isHoveringEdit ? widget.darkColor : Colors.transparent;

    return SizedBox(
      height: 40,
      child: ElevatedButton.icon(
        onPressed: widget.onEdit,
        icon: Icon(Icons.edit_rounded, size: 18, color: textColor),
        label: Text(
          'ویرایش',
          style: TextStyle(
            color: textColor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: baseColor,
          foregroundColor: textColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: borderColor,
              width: _isHoveringEdit ? 1.5 : 0,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
      ),
    );
  }

  // ============================================================
  // 📌 Delete Button (بدون تغییر)
  // ============================================================
  Widget _buildDeleteButton(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ElevatedButton.icon(
        onPressed: widget.isDeleting ? null : widget.onDelete,
        icon: widget.isDeleting
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.red,
                ),
              )
            : Icon(Icons.delete_rounded, size: 18, color: Colors.red),
        label: Text(
          'حذف',
          style: TextStyle(
            color: Colors.red,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red.withOpacity(0.1),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: Colors.red.withOpacity(0.3), width: 1),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
      ),
    );
  }
}
