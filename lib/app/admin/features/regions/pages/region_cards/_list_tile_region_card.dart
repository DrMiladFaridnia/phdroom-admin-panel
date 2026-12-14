// // lib/app/pages/regions/components/region_cards/_list_tile_region_card.dart

// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'package:responsive_grid/responsive_grid.dart';
// import '../../../../core/helpers/fuctions/helper_functions.dart';
// import '../../../../core/helpers/helpers.dart';
// import '../../../../core/theme/theme.dart';
// import '../../../../models/center_model.dart';
// import '../../../../services/services/cloud_service.dart';
// import '../../../../providers/center_provider.dart';
// import '../_center_form_dialog.dart';

// class ListTileRegionCard extends StatefulWidget {
//   const ListTileRegionCard({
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
//   State<ListTileRegionCard> createState() => _ListTileRegionCardState();
// }

// class _ListTileRegionCardState extends State<ListTileRegionCard> {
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
//     final _mqSize = MediaQuery.sizeOf(context);
//     final center = widget.center;

//     final _imageSize = responsiveValue<double>(
//       context,
//       xs: _mqSize.width < 480 ? 120 : 160,
//       md: _mqSize.width < 992 ? 180 : 210,
//     );

//     return InkWell(
//       onTap: widget.onTap,
//       onHover: (v) => setState(() => isHovering = v),
//       mouseCursor: SystemMouseCursors.click,
//       borderRadius: BorderRadius.circular(12),
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 300),
//         decoration: BoxDecoration(
//           color: center.isActive
//               ? _theme.colorScheme.primaryContainer
//               : _theme.colorScheme.tertiaryContainer.withOpacity(0.3),
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(
//             color: center.isActive
//                 ? (isHovering
//                       ? _theme.colorScheme.primary.withOpacity(0.25)
//                       : Colors.transparent)
//                 : _theme.colorScheme.outline.withOpacity(0.2),
//             width: isHovering ? 1.5 : 0,
//           ),
//           boxShadow: isHovering && center.isActive
//               ? [
//                   BoxShadow(
//                     color: _theme.colorScheme.primary.withOpacity(0.08),
//                     blurRadius: 14,
//                     offset: const Offset(0, 4),
//                   ),
//                 ]
//               : null,
//         ),
//         child: Row(
//           children: [
//             // Logo
//             Stack(
//               children: [
//                 ClipRRect(
//                   borderRadius: const BorderRadius.horizontal(
//                     left: Radius.circular(12),
//                   ),
//                   child: SizedBox(
//                     height: _imageSize,
//                     width: _imageSize,
//                     child: center.logoUrl != null && center.logoUrl!.isNotEmpty
//                         ? AnimageWidget(
//                             imagePath: center.logoUrl!,
//                             height: _imageSize,
//                             width: _imageSize,
//                             fit: BoxFit.cover,
//                           )
//                         : Container(
//                             color: _theme.colorScheme.primaryContainer,
//                             child: Icon(
//                               Icons.business_rounded,
//                               size: 48,
//                               color: _theme.colorScheme.primary.withOpacity(
//                                 0.3,
//                               ),
//                             ),
//                           ),
//                   ),
//                 ),
//                 if (!center.isActive)
//                   Positioned.fill(
//                     child: ClipRRect(
//                       borderRadius: const BorderRadius.horizontal(
//                         left: Radius.circular(12),
//                       ),
//                       child: Container(
//                         color: Colors.black.withOpacity(0.3),
//                         child: Center(
//                           child: Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 12,
//                               vertical: 4,
//                             ),
//                             decoration: BoxDecoration(
//                               color: Colors.black54,
//                               borderRadius: BorderRadius.circular(16),
//                             ),
//                             child: const Text(
//                               'غیرفعال',
//                               style: TextStyle(
//                                 color: Colors.white,
//                                 fontSize: 12,
//                                 fontWeight: FontWeight.w600,
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//               ],
//             ),

//             // Details
//             Expanded(
//               child: Padding(
//                 padding: EdgeInsets.all(
//                   responsiveValue<double>(context, xs: 14, md: 18),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     // Name + status + more button
//                     Row(
//                       children: [
//                         Expanded(
//                           child: Text(
//                             center.name,
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                             style: TextStyle(
//                               fontSize: 19,
//                               fontWeight: FontWeight.w700,
//                               color: center.isActive
//                                   ? (isHovering
//                                         ? _theme.colorScheme.primary
//                                         : _theme.colorScheme.onPrimaryContainer)
//                                   : _theme.colorScheme.onTertiaryContainer
//                                         .withOpacity(0.5),
//                             ),
//                           ),
//                         ),
//                         AnimatedContainer(
//                           duration: const Duration(milliseconds: 300),
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 10,
//                             vertical: 4,
//                           ),
//                           decoration: BoxDecoration(
//                             color: center.isActive
//                                 ? AcnooAppColors.kSuccess.withOpacity(0.12)
//                                 : AcnooAppColors.kError.withOpacity(0.1),
//                             borderRadius: BorderRadius.circular(20),
//                             border: Border.all(
//                               color: center.isActive
//                                   ? AcnooAppColors.kSuccess.withOpacity(0.4)
//                                   : AcnooAppColors.kError.withOpacity(0.3),
//                             ),
//                           ),
//                           child: Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               Container(
//                                 width: 6,
//                                 height: 6,
//                                 decoration: BoxDecoration(
//                                   shape: BoxShape.circle,
//                                   color: center.isActive
//                                       ? AcnooAppColors.kSuccess
//                                       : AcnooAppColors.kError,
//                                 ),
//                               ),
//                               const SizedBox(width: 5),
//                               Text(
//                                 center.isActive ? 'فعال' : 'غیرفعال',
//                                 style: TextStyle(
//                                   fontSize: 12,
//                                   fontWeight: FontWeight.w700,
//                                   color: center.isActive
//                                       ? AcnooAppColors.kSuccess
//                                       : AcnooAppColors.kError,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                         const SizedBox(width: 8),
//                         _buildMoreButton(context),
//                       ],
//                     ),
//                     const SizedBox(height: 6),

//                     if (center.description.isNotEmpty) ...[
//                       Row(
//                         children: [
//                           Icon(
//                             Icons.description_outlined,
//                             size: 16,
//                             color: _theme.colorScheme.onTertiaryContainer
//                                 .withOpacity(0.5),
//                           ),
//                           const SizedBox(width: 4),
//                           Expanded(
//                             child: Text(
//                               center.description,
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                               style: _theme.textTheme.bodyMedium?.copyWith(
//                                 fontSize: 13,
//                                 color: center.isActive
//                                     ? null
//                                     : _theme.colorScheme.onTertiaryContainer
//                                           .withOpacity(0.4),
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 4),
//                     ],

//                     Row(
//                       children: [
//                         Icon(
//                           Icons.location_on_outlined,
//                           size: 16,
//                           color: _theme.colorScheme.onTertiaryContainer
//                               .withOpacity(0.5),
//                         ),
//                         const SizedBox(width: 4),
//                         Expanded(
//                           child: Text(
//                             center.address,
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                             style: _theme.textTheme.bodyMedium?.copyWith(
//                               fontSize: 13,
//                               color: center.isActive
//                                   ? null
//                                   : _theme.colorScheme.onTertiaryContainer
//                                         .withOpacity(0.4),
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     const SizedBox(height: 12),

//                     Wrap(
//                       spacing: 10,
//                       runSpacing: 8,
//                       crossAxisAlignment: WrapCrossAlignment.center,
//                       children: [
//                         Container(
//                           height: 28,
//                           width: 1,
//                           color: _theme.colorScheme.outline.withOpacity(0.3),
//                         ),
//                         _buildViewButton(context),
//                         _buildAppsButton(context),
//                         _buildMenuButton(context),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildMoreButton(BuildContext context) {
//     if (!widget.canEdit && !widget.canDelete) {
//       return const SizedBox.shrink();
//     }

//     final _theme = Theme.of(context);
//     return Container(
//       decoration: BoxDecoration(
//         shape: BoxShape.circle,
//         color: isHovering
//             ? _theme.colorScheme.primary.withOpacity(0.08)
//             : Colors.transparent,
//       ),
//       child: PopupMenuButton<String>(
//         color: _theme.colorScheme.primaryContainer,
//         elevation: 4,
//         shadowColor: Colors.black.withOpacity(0.1),
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         icon: Icon(
//           Icons.more_vert_rounded,
//           color: _theme.colorScheme.onTertiaryContainer,
//           size: 22,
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

//   Widget _buildAppsButton(BuildContext context) {
//     return SizedBox(
//       height: 34,
//       child: ElevatedButton.icon(
//         onPressed: widget.onModulesTap,
//         icon: const Icon(Icons.apps_rounded, size: 15, color: Colors.white),
//         label: const Text('برنامه‌ها', style: TextStyle(color: Colors.white)),
//         style: ElevatedButton.styleFrom(
//           padding: const EdgeInsets.symmetric(horizontal: 14),
//           backgroundColor: AcnooAppColors.kAppsColor,
//           foregroundColor: Colors.white,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//           textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
//           visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
//           elevation: 0,
//         ),
//       ),
//     );
//   }

//   Widget _buildViewButton(BuildContext context) {
//     return SizedBox(
//       height: 34,
//       child: ElevatedButton.icon(
//         onPressed: widget.onViewTap,
//         icon: const Icon(Icons.visibility_outlined, size: 15),
//         label: const Text('مشاهده'),
//         style: ElevatedButton.styleFrom(
//           padding: const EdgeInsets.symmetric(horizontal: 14),
//           backgroundColor: AcnooAppColors.kViewColor,
//           foregroundColor: Colors.white,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//           elevation: 2,
//           shadowColor: AcnooAppColors.kViewColor.withOpacity(0.4),
//           textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
//           visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
//         ),
//       ),
//     );
//   }

//   Widget _buildMenuButton(BuildContext context) {
//     return GestureDetector(
//       onTap: widget.onMenuTap,
//       child: Container(
//         height: 34,
//         padding: const EdgeInsets.symmetric(horizontal: 14),
//         decoration: BoxDecoration(
//           gradient: LinearGradient(
//             colors: [const Color(0xff7C3AED), const Color(0xff6D28D9)],
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//           ),
//           borderRadius: BorderRadius.circular(8),
//           boxShadow: [
//             BoxShadow(
//               color: const Color(0xff7C3AED).withOpacity(0.3),
//               blurRadius: 8,
//               offset: const Offset(0, 2),
//             ),
//           ],
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.menu_outlined, size: 15, color: Colors.white),
//             const SizedBox(width: 4),
//             Text(
//               'منوها',
//               style: TextStyle(
//                 fontSize: 13,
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
