// // lib/app/pages/regions/components/region_cards/_grid_region_card.dart

// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import '../../../../core/helpers/helpers.dart';
// import '../../../../core/theme/theme.dart';
// import '../../../../models/center_model.dart';
// import '../../../../services/services/cloud_service.dart';
// import '../../../../providers/center_provider.dart';
// import '../_center_form_dialog.dart';

// class GridRegionCard extends StatefulWidget {
//   const GridRegionCard({
//     super.key,
//     required this.center,
//     required this.regionId,
//     required this.regionName,
//     this.showHoverEffect = true,
//     this.onTap,
//     this.onViewTap,
//     this.onModulesTap,
//     this.onMenuTap,
//     this.onRefresh,
//     this.canEdit = false,
//     this.canDelete = false,
//   });

//   final CenterModel center;
//   final int regionId;
//   final String regionName;
//   final bool showHoverEffect;
//   final void Function()? onTap;
//   final void Function()? onViewTap;
//   final void Function()? onModulesTap;
//   final void Function()? onMenuTap;
//   final VoidCallback? onRefresh;
//   final bool canEdit;
//   final bool canDelete;

//   @override
//   State<GridRegionCard> createState() => _GridRegionCardState();
// }

// class _GridRegionCardState extends State<GridRegionCard> {
//   bool isHovering = false;
//   final CloudService _cloudService = CloudService();

//   Future<void> _handleEdit() async {
//     if (!widget.canEdit) return;

//     final result = await showDialog<bool>(
//       context: context,
//       builder: (context) => CenterFormDialog(
//         regionId: widget.regionId,
//         regionName: widget.regionName,
//         center: widget.center,
//         onSuccess: widget.onRefresh,
//       ),
//     );
//     if (result == true) {
//       widget.onRefresh?.call();
//     }
//   }

//   Future<void> _handleDelete() async {
//     if (!widget.canDelete) return;

//     final confirm = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//         title: const Text(
//           'حذف مرکز',
//           style: TextStyle(
//             fontFamily: 'Vazirmatn',
//             fontWeight: FontWeight.w700,
//           ),
//         ),
//         content: Text(
//           'آیا از حذف مرکز "${widget.center.name}" مطمئنید؟',
//           style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 14),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: const Text(
//               'لغو',
//               style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14),
//             ),
//           ),
//           TextButton(
//             onPressed: () => Navigator.pop(context, true),
//             style: TextButton.styleFrom(foregroundColor: AcnooAppColors.kError),
//             child: const Text(
//               'حذف',
//               style: TextStyle(
//                 fontFamily: 'Vazirmatn',
//                 fontSize: 14,
//                 color: AcnooAppColors.kError,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );

//     if (confirm == true) {
//       final centerProvider = Provider.of<CenterProvider>(
//         context,
//         listen: false,
//       );

//       final result = await _cloudService.deleteCenter(
//         id: widget.center.id,
//         centerId: centerProvider.centerId,
//         regionId: centerProvider.regionId,
//       );

//       if (result['success']) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(result['message'] ?? 'مرکز با موفقیت حذف شد'),
//             backgroundColor: AcnooAppColors.kSuccess,
//           ),
//         );
//         widget.onRefresh?.call();
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text(result['error'] ?? 'خطا در حذف مرکز'),
//             backgroundColor: AcnooAppColors.kError,
//           ),
//         );
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final _theme = Theme.of(context);
//     final center = widget.center;

//     return LayoutBuilder(
//       builder: (context, constraints) {
//         final _size = constraints.biggest;

//         return InkWell(
//           onTap: widget.onTap,
//           onHover: (v) => setState(() => isHovering = v),
//           mouseCursor: SystemMouseCursors.click,
//           child: AnimatedContainer(
//             duration: const Duration(milliseconds: 300),
//             decoration: BoxDecoration(
//               color: center.isActive
//                   ? _theme.colorScheme.primaryContainer
//                   : _theme.colorScheme.tertiaryContainer.withOpacity(0.3),
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(
//                 color: center.isActive
//                     ? (isHovering
//                           ? _theme.colorScheme.primary.withOpacity(0.3)
//                           : Colors.transparent)
//                     : _theme.colorScheme.outline.withOpacity(0.2),
//                 width: isHovering ? 1.5 : 0,
//               ),
//               boxShadow: isHovering && center.isActive
//                   ? [
//                       BoxShadow(
//                         color: _theme.colorScheme.primary.withOpacity(0.1),
//                         blurRadius: 16,
//                         offset: const Offset(0, 4),
//                       ),
//                     ]
//                   : null,
//             ),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Logo
//                 ConstrainedBox(
//                   constraints: BoxConstraints.tight(
//                     Size(double.maxFinite, _size.height / 2.4),
//                   ),
//                   child: Stack(
//                     children: [
//                       Positioned.fill(
//                         child: ClipRRect(
//                           borderRadius: const BorderRadius.vertical(
//                             top: Radius.circular(16),
//                           ),
//                           child:
//                               center.logoUrl != null &&
//                                   center.logoUrl!.isNotEmpty
//                               ? AnimageWidget(
//                                   imagePath: center.logoUrl!,
//                                   fit: BoxFit.cover,
//                                 )
//                               : Container(
//                                   color: _theme.colorScheme.primaryContainer,
//                                   child: Center(
//                                     child: Icon(
//                                       Icons.business_rounded,
//                                       size: 48,
//                                       color: _theme.colorScheme.primary
//                                           .withOpacity(0.3),
//                                     ),
//                                   ),
//                                 ),
//                         ),
//                       ),
//                       if (!center.isActive)
//                         Positioned.fill(
//                           child: Container(
//                             color: Colors.black.withOpacity(0.4),
//                             child: Center(
//                               child: Container(
//                                 padding: const EdgeInsets.symmetric(
//                                   horizontal: 16,
//                                   vertical: 8,
//                                 ),
//                                 decoration: BoxDecoration(
//                                   color: Colors.black54,
//                                   borderRadius: BorderRadius.circular(20),
//                                 ),
//                                 child: const Text(
//                                   'غیرفعال',
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontSize: 14,
//                                     fontWeight: FontWeight.w600,
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                       Positioned(
//                         top: 8,
//                         right: 8,
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 8,
//                             vertical: 4,
//                           ),
//                           decoration: BoxDecoration(
//                             color: center.isActive
//                                 ? AcnooAppColors.kSuccess.withOpacity(0.85)
//                                 : AcnooAppColors.kError.withOpacity(0.85),
//                             borderRadius: BorderRadius.circular(6),
//                           ),
//                           child: Text(
//                             center.isActive ? 'فعال' : 'غیرفعال',
//                             style: const TextStyle(
//                               color: Colors.white,
//                               fontSize: 11,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                         ),
//                       ),
//                       Positioned(
//                         top: 8,
//                         left: 8,
//                         child: _buildMoreButton(context),
//                       ),
//                     ],
//                   ),
//                 ),

//                 // Info
//                 Expanded(
//                   child: Container(
//                     margin: const EdgeInsetsDirectional.fromSTEB(
//                       14,
//                       12,
//                       14,
//                       14,
//                     ),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               center.name,
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                               style: TextStyle(
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.w700,
//                                 color: center.isActive
//                                     ? (isHovering
//                                           ? _theme.colorScheme.primary
//                                           : _theme
//                                                 .colorScheme
//                                                 .onPrimaryContainer)
//                                     : _theme.colorScheme.onTertiaryContainer
//                                           .withOpacity(0.5),
//                               ),
//                             ),
//                             const SizedBox(height: 4),
//                             if (center.description.isNotEmpty)
//                               Text(
//                                 center.description,
//                                 maxLines: 1,
//                                 overflow: TextOverflow.ellipsis,
//                                 style: _theme.textTheme.bodyMedium?.copyWith(
//                                   fontSize: 13,
//                                   color: center.isActive
//                                       ? null
//                                       : _theme.colorScheme.onTertiaryContainer
//                                             .withOpacity(0.4),
//                                 ),
//                               ),
//                             const SizedBox(height: 4),
//                             Row(
//                               children: [
//                                 Icon(
//                                   Icons.location_on_outlined,
//                                   size: 16,
//                                   color: _theme.colorScheme.onTertiaryContainer
//                                       .withOpacity(0.5),
//                                 ),
//                                 const SizedBox(width: 4),
//                                 Expanded(
//                                   child: Text(
//                                     center.address,
//                                     maxLines: 1,
//                                     overflow: TextOverflow.ellipsis,
//                                     style: _theme.textTheme.bodyMedium
//                                         ?.copyWith(
//                                           fontSize: 13,
//                                           color: center.isActive
//                                               ? null
//                                               : _theme
//                                                     .colorScheme
//                                                     .onTertiaryContainer
//                                                     .withOpacity(0.4),
//                                         ),
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 10),

//                         Row(
//                           children: [
//                             const Spacer(),
//                             _buildAppsButton(context, compact: true),
//                           ],
//                         ),
//                         const SizedBox(height: 8),

//                         Row(
//                           children: [
//                             _buildViewButton(context, compact: true),
//                             const SizedBox(width: 8),
//                             Expanded(
//                               child: _buildMenuButton(context, compact: true),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildMoreButton(BuildContext context) {
//     if (!widget.canEdit && !widget.canDelete) {
//       return const SizedBox.shrink();
//     }

//     final _theme = Theme.of(context);
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.black.withOpacity(0.5),
//         shape: BoxShape.circle,
//         border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
//       ),
//       child: PopupMenuButton<String>(
//         color: _theme.colorScheme.primaryContainer,
//         elevation: 4,
//         shadowColor: Colors.black.withOpacity(0.1),
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         icon: const Icon(
//           Icons.more_vert_rounded,
//           color: Colors.white,
//           size: 20,
//         ),
//         offset: const Offset(0, 4),
//         onSelected: (value) {
//           if (value == 'edit') {
//             _handleEdit();
//           } else if (value == 'delete') {
//             _handleDelete();
//           }
//         },
//         itemBuilder: (context) => [
//           if (widget.canEdit)
//             PopupMenuItem(
//               value: 'edit',
//               child: Row(
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.all(6),
//                     decoration: BoxDecoration(
//                       color: _theme.colorScheme.primary.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Icon(
//                       Icons.edit_rounded,
//                       size: 18,
//                       color: _theme.colorScheme.primary,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Text(
//                     'ویرایش',
//                     style: _theme.textTheme.bodyMedium?.copyWith(
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           if (widget.canDelete)
//             PopupMenuItem(
//               value: 'delete',
//               child: Row(
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.all(6),
//                     decoration: BoxDecoration(
//                       color: AcnooAppColors.kError.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Icon(
//                       Icons.delete_rounded,
//                       size: 18,
//                       color: AcnooAppColors.kError,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Text(
//                     'حذف',
//                     style: _theme.textTheme.bodyMedium?.copyWith(
//                       fontWeight: FontWeight.w500,
//                       color: AcnooAppColors.kError,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   Widget _buildAppsButton(BuildContext context, {bool compact = false}) {
//     return SizedBox(
//       height: compact ? 30 : 36,
//       child: ElevatedButton.icon(
//         onPressed: widget.onModulesTap,
//         icon: Icon(
//           Icons.apps_rounded,
//           size: compact ? 14 : 16,
//           color: Colors.white,
//         ),
//         label: Text(
//           compact ? 'برنامه' : 'برنامه‌ها',
//           style: const TextStyle(color: Colors.white, fontSize: 12),
//         ),
//         style: ElevatedButton.styleFrom(
//           padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
//           backgroundColor: AcnooAppColors.kAppsColor,
//           foregroundColor: Colors.white,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//           visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
//           textStyle: TextStyle(
//             fontSize: compact ? 11 : 12,
//             fontWeight: FontWeight.w600,
//             color: Colors.white,
//           ),
//           elevation: 0,
//           minimumSize: Size(compact ? 70 : 80, compact ? 30 : 36),
//         ),
//       ),
//     );
//   }

//   Widget _buildViewButton(BuildContext context, {bool compact = false}) {
//     return SizedBox(
//       height: compact ? 30 : 36,
//       child: ElevatedButton.icon(
//         onPressed: widget.onViewTap,
//         icon: Icon(
//           Icons.visibility_outlined,
//           size: compact ? 14 : 16,
//           color: Colors.white,
//         ),
//         label: Text(
//           'مشاهده',
//           style: const TextStyle(color: Colors.white, fontSize: 12),
//         ),
//         style: ElevatedButton.styleFrom(
//           padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
//           backgroundColor: AcnooAppColors.kViewColor,
//           foregroundColor: Colors.white,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//           visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
//           textStyle: TextStyle(
//             fontSize: compact ? 11 : 12,
//             fontWeight: FontWeight.w600,
//             color: Colors.white,
//           ),
//           elevation: 2,
//           shadowColor: AcnooAppColors.kViewColor.withOpacity(0.4),
//           minimumSize: Size(compact ? 70 : 80, compact ? 30 : 36),
//         ),
//       ),
//     );
//   }

//   Widget _buildMenuButton(BuildContext context, {bool compact = false}) {
//     return GestureDetector(
//       onTap: widget.onMenuTap,
//       child: Container(
//         height: compact ? 30 : 36,
//         padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             colors: [const Color(0xff7C3AED), const Color(0xff6D28D9)],
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//           ),
//           borderRadius: BorderRadius.circular(8),
//           border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               Icons.menu_outlined,
//               size: compact ? 14 : 16,
//               color: Colors.white,
//             ),
//             const SizedBox(width: 4),
//             Text(
//               'منوها',
//               style: TextStyle(
//                 fontSize: compact ? 11 : 12,
//                 fontWeight: FontWeight.w600,
//                 color: Colors.white,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
