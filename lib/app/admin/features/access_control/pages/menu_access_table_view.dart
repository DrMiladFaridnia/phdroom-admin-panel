// // lib/app/pages/access_control/role_menu_access_bulk_view.dart

// import 'dart:ui';
// import 'package:flutter/material.dart';
// import 'package:dropdown_button2/dropdown_button2.dart';
// import 'package:provider/provider.dart';
// import 'package:responsive_framework/responsive_framework.dart' as rf;
// import 'package:go_router/go_router.dart';

// import '../../core/helpers/field_styles/field_styles.dart';
// import '../../core/theme/theme.dart';
// import '../../widgets/widgets.dart';
// import '../../providers/role_menu_access_provider.dart';
// import '../../providers/role_provider.dart';
// import '../../providers/center_provider.dart';
// import '../../providers/permission_provider.dart';
// import '../../providers/auth_provider.dart'; // ✅ اضافه شد
// import '../../models/role_model.dart';
// import '../../models/role_menu_access_response.dart';
// import 'widgets/menu_permission_table.dart';

// const int MENU_ID_ROLE_ACCESS = 8;

// class RoleMenuAccessBulkView extends StatefulWidget {
//   const RoleMenuAccessBulkView({super.key});

//   @override
//   State<RoleMenuAccessBulkView> createState() => _RoleMenuAccessBulkViewState();
// }

// class _RoleMenuAccessBulkViewState extends State<RoleMenuAccessBulkView> {
//   final ScrollController _scrollController = ScrollController();
//   final ScrollController _tableScrollController = ScrollController();
//   bool _permissionsLoaded = false;
//   bool _canView = false;
//   bool _canEdit = false;
//   bool _canAdd = false;
//   bool _isDisposed = false;
//   bool _isInitialized = false;

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if (!_isDisposed && mounted && !_isInitialized) {
//         _isInitialized = true;
//         _resetAndLoad();
//       }
//     });
//   }

//   @override
//   void dispose() {
//     _isDisposed = true;
//     _scrollController.dispose();
//     _tableScrollController.dispose();
//     super.dispose();
//   }

//   Future<void> _resetAndLoad() async {
//     if (_isDisposed || !mounted) return;
//     final provider = Provider.of<RoleMenuAccessProvider>(
//       context,
//       listen: false,
//     );
//     provider.resetSilent();
//     await _loadPermissionsAndData();
//   }

//   // ============================================================
//   // ✅ اصلاح: اضافه شدن چک سوپرادمین
//   // ============================================================
//   Future<void> _loadPermissionsAndData() async {
//     if (_isDisposed || !mounted) return;

//     final authProvider = Provider.of<AuthProvider>(context, listen: false);
//     final centerProvider = Provider.of<CenterProvider>(context, listen: false);
//     final permProvider = Provider.of<PermissionProvider>(
//       context,
//       listen: false,
//     );
//     permProvider.clearCache();

//     // ✅ اگر سوپرادمین است، همه دسترسی‌ها را true کن
//     if (authProvider.user?.isSuperuser == true) {
//       if (mounted && !_isDisposed) {
//         setState(() {
//           _canView = true;
//           _canAdd = true;
//           _canEdit = true;
//           _permissionsLoaded = true;
//         });
//       }
//       await _loadRoles();
//       return;
//     }

//     // ✅ اگر سوپرادمین نیست، از سرور بپرس
//     final canView = await permProvider.hasPermission(
//       menuId: MENU_ID_ROLE_ACCESS,
//       action: 'view',
//       centerId: centerProvider.centerId,
//       regionId: centerProvider.regionId,
//     );
//     if (_isDisposed || !mounted) return;

//     final canAdd = await permProvider.hasPermission(
//       menuId: MENU_ID_ROLE_ACCESS,
//       action: 'add',
//       centerId: centerProvider.centerId,
//       regionId: centerProvider.regionId,
//     );
//     if (_isDisposed || !mounted) return;

//     final canEdit = await permProvider.hasPermission(
//       menuId: MENU_ID_ROLE_ACCESS,
//       action: 'edit',
//       centerId: centerProvider.centerId,
//       regionId: centerProvider.regionId,
//     );
//     if (_isDisposed || !mounted) return;

//     if (mounted && !_isDisposed) {
//       setState(() {
//         _canView = canView;
//         _canAdd = canAdd;
//         _canEdit = canEdit;
//         _permissionsLoaded = true;
//       });
//     }

//     if (_canView && !_isDisposed && mounted) {
//       await _loadRoles();
//     }
//   }

//   Future<void> _loadRoles() async {
//     if (_isDisposed || !mounted) return;
//     final roleProvider = Provider.of<RoleProvider>(context, listen: false);
//     final centerProvider = Provider.of<CenterProvider>(context, listen: false);
//     await roleProvider.loadRoles(
//       centerId: centerProvider.centerId,
//       regionId: centerProvider.regionId,
//     );
//   }

//   Future<void> _selectRole(RoleModel role) async {
//     if (_isDisposed || !mounted) return;
//     final provider = Provider.of<RoleMenuAccessProvider>(
//       context,
//       listen: false,
//     );
//     final centerProvider = Provider.of<CenterProvider>(context, listen: false);

//     int centerId;
//     int regionId;

//     if (role.isGlobal) {
//       centerId = -1;
//       regionId = 0;
//     } else if (role.isRegion) {
//       centerId = -1;
//       regionId = role.regionId;
//     } else if (role.isCenter) {
//       centerId = role.centerId;
//       regionId = -1;
//     } else {
//       centerId = centerProvider.centerId;
//       regionId = centerProvider.regionId;
//     }

//     if (role.setCenter) {
//       if (centerId == -1 && regionId == -1) {
//         if (centerProvider.regionId == 0) {
//           regionId = 0;
//         } else {
//           regionId = centerProvider.regionId;
//           if (regionId == -1) {
//             regionId = 0;
//           }
//         }
//       }
//     }

//     await provider.selectRole(
//       role: role,
//       centerId: centerId,
//       regionId: regionId,
//     );
//   }

//   Future<void> _saveAccess() async {
//     if (_isDisposed || !mounted) return;
//     final provider = Provider.of<RoleMenuAccessProvider>(
//       context,
//       listen: false,
//     );
//     final centerProvider = Provider.of<CenterProvider>(context, listen: false);

//     if (provider.selectedRole == null) return;

//     final role = provider.selectedRole!;

//     int centerId;
//     int regionId;

//     if (role.isGlobal) {
//       centerId = -1;
//       regionId = 0;
//     } else if (role.isRegion) {
//       centerId = -1;
//       regionId = role.regionId;
//     } else if (role.isCenter) {
//       centerId = role.centerId;
//       regionId = -1;
//     } else {
//       centerId = centerProvider.centerId;
//       regionId = centerProvider.regionId;
//     }

//     if (role.setCenter) {
//       if (centerId == -1 && regionId == -1) {
//         regionId = centerProvider.regionId;
//         if (regionId == -1) {
//           regionId = 0;
//         }
//       }
//     }

//     final success = await provider.saveAccess(
//       centerId: centerId,
//       regionId: regionId,
//     );

//     if (_isDisposed || !mounted) return;
//     _showSnackBar(
//       context,
//       message: success
//           ? (provider.successMessage ?? 'دسترسی‌ها ذخیره شد')
//           : (provider.error ?? 'خطا در ذخیره‌سازی'),
//       isSuccess: success,
//     );
//   }

//   void _showSnackBar(
//     BuildContext context, {
//     required String message,
//     required bool isSuccess,
//   }) {
//     if (_isDisposed || !mounted) return;
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: isSuccess
//             ? AcnooAppColors.kSuccess
//             : AcnooAppColors.kError,
//         behavior: SnackBarBehavior.floating,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//         margin: const EdgeInsets.all(16),
//       ),
//     );
//   }

//   Future<void> _showConfirmDialog({
//     required BuildContext context,
//     required String cardTitle,
//     required VoidCallback onConfirm,
//   }) async {
//     if (_isDisposed || !mounted) return;

//     final confirmed = await showDialog<bool>(
//       context: context,
//       barrierDismissible: true,
//       builder: (context) => AlertDialog(
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//         title: Row(
//           children: [
//             Icon(
//               Icons.warning_amber_rounded,
//               color: AcnooAppColors.kWarning,
//               size: 28,
//             ),
//             const SizedBox(width: 12),
//             const Text(
//               'تغییر وضعیت انتخاب',
//               style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
//             ),
//           ],
//         ),
//         content: Text(
//           'آیا مطمئن هستید که می‌خواهید وضعیت انتخاب '
//           '«$cardTitle» را تغییر دهید؟',
//           style: const TextStyle(fontSize: 15, height: 1.5),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             style: TextButton.styleFrom(
//               foregroundColor: AcnooAppColors.kNeutral600,
//             ),
//             child: const Text('لغو'),
//           ),
//           ElevatedButton(
//             onPressed: () => Navigator.pop(context, true),
//             style: ElevatedButton.styleFrom(
//               backgroundColor: AcnooAppColors.kPrimary500,
//               foregroundColor: Colors.white,
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(8),
//               ),
//             ),
//             child: const Text('تأیید'),
//           ),
//         ],
//       ),
//     );

//     if (_isDisposed || !mounted) return;
//     if (confirmed == true) {
//       onConfirm();
//     }
//   }

//   void _handleBackPress() {
//     if (_isDisposed || !mounted) return;

//     final provider = Provider.of<RoleMenuAccessProvider>(
//       context,
//       listen: false,
//     );
//     provider.resetSilent();

//     if (context.canPop()) {
//       context.pop();
//     } else {
//       context.go('/dashboard');
//     }
//   }

//   void _selectAllPermissions() {
//     if (_isDisposed || !mounted) return;
//     final provider = Provider.of<RoleMenuAccessProvider>(
//       context,
//       listen: false,
//     );

//     if (provider.accessData == null) return;

//     for (var menu in provider.accessData!.flatMenus) {
//       menu.canView = true;
//       menu.canAdd = true;
//       menu.canEdit = true;
//       menu.canDelete = true;
//     }

//     if (provider.accessData!.cardMenus != null) {
//       for (var menus in provider.accessData!.cardMenus!.values) {
//         for (var menu in menus) {
//           menu.canView = true;
//           menu.canAdd = true;
//           menu.canEdit = true;
//           menu.canDelete = true;
//         }
//       }
//     }

//     provider.selectAllCards(true);

//     _showSnackBar(
//       context,
//       message: 'همه دسترسی‌ها انتخاب شدند',
//       isSuccess: true,
//     );
//   }

//   // ============================================================
//   // 📌 build اصلی
//   // ============================================================
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final roleProvider = Provider.of<RoleProvider>(context);
//     final accessProvider = Provider.of<RoleMenuAccessProvider>(context);

//     if (_isDisposed) return const SizedBox.shrink();

//     if (!_permissionsLoaded || roleProvider.isLoadingList) {
//       return const Scaffold(body: Center(child: CircularProgressIndicator()));
//     }

//     if (!_canView) {
//       return Scaffold(
//         body: Center(
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(
//                 Icons.shield_rounded,
//                 size: 64,
//                 color: AcnooAppColors.kNeutral400,
//               ),
//               const SizedBox(height: 16),
//               Text(
//                 'شما دسترسی لازم برای مشاهدهٔ این بخش را ندارید.',
//                 style: theme.textTheme.titleMedium?.copyWith(
//                   color: AcnooAppColors.kNeutral500,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       );
//     }

//     return Scaffold(
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: ShadowContainer(
//           showHeader: false,
//           contentPadding: EdgeInsets.zero,
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               _buildHeader(context, roleProvider, accessProvider),

//               if (accessProvider.error != null)
//                 _buildMessage(
//                   accessProvider.error!,
//                   AcnooAppColors.kError,
//                   Icons.error_outline,
//                   accessProvider,
//                 ),
//               if (accessProvider.successMessage != null)
//                 _buildMessage(
//                   accessProvider.successMessage!,
//                   AcnooAppColors.kSuccess,
//                   Icons.check_circle,
//                   accessProvider,
//                 ),

//               if (accessProvider.selectedRole != null)
//                 _buildTopActions(context, accessProvider),

//               Expanded(
//                 child: accessProvider.isLoading
//                     ? const Center(child: CircularProgressIndicator())
//                     : accessProvider.accessData == null
//                     ? _buildEmptyState(context)
//                     : _buildContent(context, accessProvider),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   // ============================================================
//   // ✅ دکمه‌های بالایی
//   // ============================================================
//   Widget _buildTopActions(
//     BuildContext context,
//     RoleMenuAccessProvider provider,
//   ) {
//     debugPrint(
//       '🔍 _canView: $_canView, _permissionsLoaded: $_permissionsLoaded',
//     );

//     final theme = Theme.of(context);
//     final canEdit = _canEdit || _canAdd;

//     final isColleague =
//         provider.selectedRole?.setCenter == true &&
//         provider.accessData?.listType != 'menus';
//     final listTypeLabel = provider.accessData?.listTypePluralLabel ?? 'منوها';

//     return Padding(
//       padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//             decoration: BoxDecoration(
//               color: theme.colorScheme.primary.withOpacity(0.07),
//               borderRadius: BorderRadius.circular(10),
//               border: Border.all(
//                 color: theme.colorScheme.primary.withOpacity(0.2),
//               ),
//             ),
//             child: Row(
//               children: [
//                 Icon(
//                   Icons.info_outline_rounded,
//                   color: theme.colorScheme.primary,
//                   size: 18,
//                 ),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     isColleague
//                         ? 'برای مشاهده منوهای هر ${provider.accessData?.listTypeLabel ?? 'بخش'}، روی فلش کلیک کنید. با کلیک روی کارت، وضعیت انتخاب را تغییر دهید.'
//                         : 'برای مشاهده منوها و تنظیم دسترسی‌ها، از جدول زیر استفاده کنید.',
//                     style: theme.textTheme.bodySmall?.copyWith(
//                       color: theme.colorScheme.primary,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           const SizedBox(height: 8),
//           Row(
//             children: [
//               ElevatedButton.icon(
//                 onPressed: canEdit ? _selectAllPermissions : null,
//                 icon: const Icon(Icons.select_all_rounded, size: 18),
//                 label: const Text('انتخاب همه'),
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: theme.colorScheme.primary,
//                   foregroundColor: Colors.white,
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 16,
//                     vertical: 10,
//                   ),
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 8),
//               OutlinedButton.icon(
//                 onPressed: canEdit
//                     ? () {
//                         provider.resetAllPermissions();
//                         _showSnackBar(
//                           context,
//                           message: 'دسترسی‌ها بازنشانی شد',
//                           isSuccess: true,
//                         );
//                       }
//                     : null,
//                 icon: const Icon(Icons.refresh_rounded, size: 18),
//                 label: const Text('بازنشانی'),
//                 style: OutlinedButton.styleFrom(
//                   side: BorderSide(color: theme.colorScheme.error),
//                   foregroundColor: theme.colorScheme.error,
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 16,
//                     vertical: 10,
//                   ),
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // 📌 هدر
//   // ============================================================
//   Widget _buildHeader(
//     BuildContext context,
//     RoleProvider roleProvider,
//     RoleMenuAccessProvider accessProvider,
//   ) {
//     final theme = Theme.of(context);
//     final textTheme = theme.textTheme;
//     final dropdownStyle = AcnooDropdownStyle(context);

//     final uniqueRoles = roleProvider.roles.fold<List<RoleModel>>([], (
//       list,
//       role,
//     ) {
//       if (!list.any((r) => r.id == role.id)) list.add(role);
//       return list;
//     });

//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Expanded(
//             flex: 1,
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'انتخاب نقش',
//                   style: textTheme.bodySmall?.copyWith(
//                     fontWeight: FontWeight.w600,
//                     color: theme.colorScheme.onSurface.withOpacity(0.6),
//                   ),
//                 ),
//                 const SizedBox(height: 6),
//                 DropdownButtonFormField2<int>(
//                   isExpanded: true,
//                   hint: Text('— انتخاب کنید —', style: textTheme.bodyMedium),
//                   value: accessProvider.selectedRole?.id,
//                   items: uniqueRoles.map((role) {
//                     return DropdownMenuItem<int>(
//                       value: role.id,
//                       child: Row(
//                         children: [
//                           Icon(
//                             role.setCenter
//                                 ? Icons.people_rounded
//                                 : role.isGlobal
//                                 ? Icons.admin_panel_settings_rounded
//                                 : role.isRegion
//                                 ? Icons.map_rounded
//                                 : Icons.storefront_rounded,
//                             size: 16,
//                             color: role.setCenter
//                                 ? AcnooAppColors.kSuccess
//                                 : role.isGlobal
//                                 ? theme.colorScheme.primary
//                                 : role.isRegion
//                                 ? AcnooAppColors.kInfo
//                                 : theme.colorScheme.onTertiaryContainer,
//                           ),
//                           const SizedBox(width: 8),
//                           Expanded(
//                             child: Text(
//                               role.name,
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                           ),
//                         ],
//                       ),
//                     );
//                   }).toList(),
//                   onChanged: (roleId) {
//                     if (roleId != null) {
//                       final selectedRole = uniqueRoles.firstWhere(
//                         (r) => r.id == roleId,
//                         orElse: () => throw Exception('نقش یافت نشد'),
//                       );
//                       _selectRole(selectedRole);
//                     }
//                   },
//                   buttonStyleData: dropdownStyle.buttonStyle,
//                   menuItemStyleData: dropdownStyle.menuItemStyle,
//                   iconStyleData: dropdownStyle.iconStyle,
//                   dropdownStyleData: dropdownStyle.dropdownStyle,
//                   decoration: InputDecoration(
//                     isDense: true,
//                     contentPadding: const EdgeInsets.symmetric(
//                       horizontal: 14,
//                       vertical: 12,
//                     ),
//                     border: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(8),
//                       borderSide: BorderSide(color: AcnooAppColors.kNeutral300),
//                     ),
//                     enabledBorder: OutlineInputBorder(
//                       borderRadius: BorderRadius.circular(8),
//                       borderSide: BorderSide(color: AcnooAppColors.kNeutral300),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           const Spacer(),
//           TextButton.icon(
//             onPressed: _handleBackPress,
//             icon: const Icon(Icons.arrow_back_rounded, size: 18),
//             label: const Text('بازگشت'),
//             style: TextButton.styleFrom(
//               foregroundColor: theme.colorScheme.onTertiary,
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // 📌 حالت خالی
//   // ============================================================
//   Widget _buildEmptyState(BuildContext context) {
//     debugPrint(
//       '🔍 _canView: $_canView, _permissionsLoaded: $_permissionsLoaded',
//     );

//     final theme = Theme.of(context);
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(
//             Icons.manage_accounts_rounded,
//             size: 64,
//             color: AcnooAppColors.kNeutral300,
//           ),
//           const SizedBox(height: 12),
//           Text(
//             'یک نقش را انتخاب کنید.',
//             style: theme.textTheme.bodyLarge?.copyWith(
//               color: AcnooAppColors.kNeutral400,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // 📌 پیام
//   // ============================================================
//   Widget _buildMessage(
//     String message,
//     Color color,
//     IconData icon,
//     RoleMenuAccessProvider provider,
//   ) {
//     return Container(
//       margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
//       decoration: BoxDecoration(
//         color: color.withOpacity(0.1),
//         borderRadius: BorderRadius.circular(10),
//         border: Border.all(color: color.withOpacity(0.3)),
//       ),
//       child: Row(
//         children: [
//           Icon(icon, color: color, size: 18),
//           const SizedBox(width: 10),
//           Expanded(
//             child: Text(
//               message,
//               style: TextStyle(
//                 color: color,
//                 fontWeight: FontWeight.w500,
//                 fontSize: 13,
//               ),
//             ),
//           ),
//           GestureDetector(
//             onTap: () => provider.clearMessages(),
//             child: Icon(Icons.close_rounded, color: color, size: 18),
//           ),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // 📌 محتوای اصلی
//   // ============================================================
//   Widget _buildContent(BuildContext context, RoleMenuAccessProvider provider) {
//     final data = provider.accessData!;
//     final selectedRole = data.selectedRole;
//     final isColleague =
//         selectedRole?.setCenter == true && data.listType != 'menus';

//     if (isColleague) {
//       return _buildColleagueContent(context, provider, data);
//     }
//     return _buildFlatTableContent(context, provider, data);
//   }

//   // ============================================================
//   // ✅ حالت همکار — کارت‌ها
//   // ============================================================
//   Widget _buildColleagueContent(
//     BuildContext context,
//     RoleMenuAccessProvider provider,
//     RoleMenuAccessResponse data,
//   ) {
//     final theme = Theme.of(context);
//     final canEdit = _canEdit || _canAdd;

//     return SingleChildScrollView(
//       controller: _scrollController,
//       padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           if (data.listType == 'regions' &&
//               data.cardMenus != null &&
//               data.cardMenus!.containsKey(0))
//             _buildColleagueCard(
//               context,
//               provider: provider,
//               cardId: 0,
//               title: 'مدیریت کل',
//               cardType: 'global',
//               menus: data.cardMenus![0] ?? [],
//               isSelected: data.items.any((i) => i.id == 0 && i.selected),
//             ),

//           if (data.listType == 'centers' &&
//               data.regionKey != null &&
//               data.cardMenus != null)
//             Builder(
//               builder: (_) {
//                 final regionCardId =
//                     int.tryParse(
//                       data.regionKey!.replaceAll('region_self_', ''),
//                     ) ??
//                     -1;
//                 final menus = data.cardMenus![regionCardId] ?? [];
//                 return _buildColleagueCard(
//                   context,
//                   provider: provider,
//                   cardId: regionCardId,
//                   title: 'دسترسی‌های منطقه',
//                   cardType: 'self',
//                   menus: menus,
//                   isSelected: data.items.any(
//                     (i) => i.id == regionCardId && i.selected,
//                   ),
//                 );
//               },
//             ),

//           ...data.items.where((item) => item.id != 0).map((item) {
//             final menus = data.cardMenus?[item.id] ?? [];
//             return _buildColleagueCard(
//               context,
//               provider: provider,
//               cardId: item.id,
//               title: item.name,
//               cardType: 'normal',
//               menus: menus,
//               isSelected: item.selected,
//             );
//           }),

//           const SizedBox(height: 16),
//           _buildBottomActionsInline(context, provider, canEdit),
//         ],
//       ),
//     );
//   }

//   Widget _buildColleagueCard(
//     BuildContext context, {
//     required RoleMenuAccessProvider provider,
//     required int cardId,
//     required String title,
//     required String cardType,
//     required List<MenuPermissionItem> menus,
//     required bool isSelected,
//   }) {
//     final theme = Theme.of(context);

//     Color borderColor;
//     switch (cardType) {
//       case 'global':
//         borderColor = theme.colorScheme.error;
//         break;
//       case 'self':
//         borderColor = AcnooAppColors.kInfo;
//         break;
//       default:
//         borderColor = isSelected
//             ? theme.colorScheme.primary
//             : theme.colorScheme.outline.withOpacity(0.3);
//     }

//     if (cardType != 'normal') {
//       borderColor = isSelected ? borderColor : borderColor.withOpacity(0.4);
//     }

//     return _ExpandableCard(
//       cardId: cardId,
//       title: title,
//       cardType: cardType,
//       borderColor: borderColor,
//       badgeColor: borderColor,
//       isSelected: isSelected,
//       menus: menus,
//       onToggleSelection: () {
//         _showConfirmDialog(
//           context: context,
//           cardTitle: title,
//           onConfirm: () => provider.toggleCardSelection(cardId),
//         );
//       },
//       onPermissionChanged: (menuId, permission, value) =>
//           provider.toggleCardMenuPermission(
//             cardId: cardId,
//             menuId: menuId,
//             permission: permission,
//             value: value,
//           ),
//       onToggleAll: (value) =>
//           provider.toggleAllPermissionsInCard(cardId, value),
//     );
//   }

//   // ============================================================
//   // ✅ حالت غیرهمکار — جدول
//   // ============================================================
//   Widget _buildFlatTableContent(
//     BuildContext context,
//     RoleMenuAccessProvider provider,
//     RoleMenuAccessResponse data,
//   ) {
//     final theme = Theme.of(context);
//     final canEdit = _canEdit || _canAdd;
//     final isMobile = rf.ResponsiveBreakpoints.of(
//       context,
//     ).smallerThan(rf.TABLET);

//     if (data.flatMenus.isEmpty) {
//       return Center(
//         child: Padding(
//           padding: const EdgeInsets.all(32),
//           child: Text(
//             'هیچ منویی برای این نقش یافت نشد.',
//             style: theme.textTheme.bodyMedium?.copyWith(
//               color: AcnooAppColors.kNeutral400,
//             ),
//           ),
//         ),
//       );
//     }

//     return SingleChildScrollView(
//       controller: _scrollController,
//       padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.stretch,
//         children: [
//           Container(
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(12),
//               color: Colors.white,
//               border: Border.all(
//                 color: theme.colorScheme.outline.withOpacity(0.2),
//                 width: 1,
//               ),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withOpacity(0.04),
//                   blurRadius: 8,
//                   offset: const Offset(0, 2),
//                 ),
//               ],
//             ),
//             child: isMobile
//                 ? SingleChildScrollView(
//                     scrollDirection: Axis.horizontal,
//                     controller: _tableScrollController,
//                     padding: const EdgeInsets.all(8),
//                     child: IntrinsicWidth(
//                       child: MenuPermissionTable(
//                         menus: data.flatMenus,
//                         onPermissionChanged: (menuId, permission, value) {
//                           provider.toggleFlatMenuPermission(
//                             menuId: menuId,
//                             permission: permission,
//                             value: value,
//                           );
//                         },
//                         onToggleAll: (permission, value) {
//                           provider.toggleAllFlatPermissions(permission, value);
//                         },
//                       ),
//                     ),
//                   )
//                 : Padding(
//                     padding: const EdgeInsets.all(8),
//                     child: MenuPermissionTable(
//                       menus: data.flatMenus,
//                       onPermissionChanged: (menuId, permission, value) {
//                         provider.toggleFlatMenuPermission(
//                           menuId: menuId,
//                           permission: permission,
//                           value: value,
//                         );
//                       },
//                       onToggleAll: (permission, value) {
//                         provider.toggleAllFlatPermissions(permission, value);
//                       },
//                     ),
//                   ),
//           ),

//           const SizedBox(height: 16),
//           _buildBottomActionsInline(context, provider, canEdit),
//         ],
//       ),
//     );
//   }

//   // ============================================================
//   // ✅ دکمه‌های پایین
//   // ============================================================
//   Widget _buildBottomActionsInline(
//     BuildContext context,
//     RoleMenuAccessProvider provider,
//     bool canEdit,
//   ) {
//     final theme = Theme.of(context);

//     return Container(
//       padding: const EdgeInsets.symmetric(vertical: 12),
//       decoration: BoxDecoration(
//         border: Border(
//           top: BorderSide(color: theme.colorScheme.outline.withOpacity(0.2)),
//         ),
//       ),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.end,
//         children: [
//           OutlinedButton(
//             onPressed: canEdit
//                 ? () {
//                     provider.resetAllPermissions();
//                     _showSnackBar(
//                       context,
//                       message: 'دسترسی‌ها بازنشانی شد',
//                       isSuccess: true,
//                     );
//                   }
//                 : null,
//             style: OutlinedButton.styleFrom(
//               side: BorderSide(color: theme.colorScheme.error),
//               foregroundColor: theme.colorScheme.error,
//               padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(8),
//               ),
//             ),
//             child: const Text('بازنشانی'),
//           ),
//           const SizedBox(width: 12),
//           ElevatedButton(
//             onPressed: canEdit && provider.selectedRole != null
//                 ? _saveAccess
//                 : null,
//             style: ElevatedButton.styleFrom(
//               backgroundColor: theme.colorScheme.primary,
//               foregroundColor: Colors.white,
//               padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(8),
//               ),
//             ),
//             child: provider.isSaving
//                 ? const SizedBox(
//                     width: 20,
//                     height: 20,
//                     child: CircularProgressIndicator(
//                       strokeWidth: 2,
//                       color: Colors.white,
//                     ),
//                   )
//                 : const Text('ذخیره دسترسی‌ها'),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // ============================================================
// // 📌 کارت Accordion
// // ============================================================
// class _ExpandableCard extends StatefulWidget {
//   const _ExpandableCard({
//     required this.cardId,
//     required this.title,
//     required this.cardType,
//     required this.borderColor,
//     required this.badgeColor,
//     required this.isSelected,
//     required this.menus,
//     required this.onToggleSelection,
//     required this.onPermissionChanged,
//     required this.onToggleAll,
//   });

//   final int cardId;
//   final String title;
//   final String cardType;
//   final Color borderColor;
//   final Color badgeColor;
//   final bool isSelected;
//   final List<MenuPermissionItem> menus;
//   final VoidCallback onToggleSelection;
//   final void Function(int menuId, String permission, bool value)
//   onPermissionChanged;
//   final void Function(bool value) onToggleAll;

//   @override
//   State<_ExpandableCard> createState() => _ExpandableCardState();
// }

// class _ExpandableCardState extends State<_ExpandableCard> {
//   bool _expanded = false;

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final isMobile = rf.ResponsiveBreakpoints.of(
//       context,
//     ).smallerThan(rf.TABLET);

//     return Container(
//       margin: const EdgeInsets.only(bottom: 8),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(12),
//         color: Colors.white,
//         border: Border.all(
//           color: widget.isSelected
//               ? widget.borderColor
//               : theme.colorScheme.outline.withOpacity(0.2),
//           width: widget.isSelected ? 2 : 1,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.04),
//             blurRadius: 8,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           InkWell(
//             onTap: widget.onToggleSelection,
//             borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
//             child: Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
//               child: Row(
//                 children: [
//                   Container(
//                     width: 4,
//                     height: 28,
//                     decoration: BoxDecoration(
//                       color: widget.borderColor,
//                       borderRadius: BorderRadius.circular(2),
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   Icon(
//                     widget.cardType == 'global'
//                         ? Icons.admin_panel_settings_rounded
//                         : widget.cardType == 'self'
//                         ? Icons.map_rounded
//                         : Icons.storefront_rounded,
//                     size: 18,
//                     color: widget.borderColor,
//                   ),
//                   const SizedBox(width: 10),
//                   Expanded(
//                     child: Text(
//                       widget.title,
//                       style: theme.textTheme.bodyMedium?.copyWith(
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ),
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 12,
//                       vertical: 4,
//                     ),
//                     decoration: BoxDecoration(
//                       color: widget.isSelected
//                           ? AcnooAppColors.kSuccess.withOpacity(0.15)
//                           : AcnooAppColors.kError.withOpacity(0.15),
//                       borderRadius: BorderRadius.circular(16),
//                       border: Border.all(
//                         color: widget.isSelected
//                             ? AcnooAppColors.kSuccess
//                             : AcnooAppColors.kError,
//                         width: 1.5,
//                       ),
//                     ),
//                     child: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Icon(
//                           widget.isSelected ? Icons.check_circle : Icons.cancel,
//                           size: 14,
//                           color: widget.isSelected
//                               ? AcnooAppColors.kSuccess
//                               : AcnooAppColors.kError,
//                         ),
//                         const SizedBox(width: 4),
//                         Text(
//                           widget.isSelected ? 'انتخاب شده' : 'انتخاب نشده',
//                           style: TextStyle(
//                             fontSize: 11,
//                             fontWeight: FontWeight.w600,
//                             color: widget.isSelected
//                                 ? AcnooAppColors.kSuccess
//                                 : AcnooAppColors.kError,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(width: 8),
//                   GestureDetector(
//                     onTap: () => setState(() => _expanded = !_expanded),
//                     behavior: HitTestBehavior.opaque,
//                     child: Padding(
//                       padding: const EdgeInsets.all(4),
//                       child: Icon(
//                         _expanded
//                             ? Icons.expand_less_rounded
//                             : Icons.expand_more_rounded,
//                         color: theme.colorScheme.onTertiary,
//                         size: 24,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           if (_expanded) ...[
//             Divider(
//               height: 1,
//               color: theme.colorScheme.outline.withOpacity(0.15),
//             ),
//             isMobile
//                 ? SingleChildScrollView(
//                     scrollDirection: Axis.horizontal,
//                     padding: const EdgeInsets.all(8),
//                     child: IntrinsicWidth(
//                       child: MenuPermissionTable(
//                         menus: widget.menus,
//                         onPermissionChanged: widget.onPermissionChanged,
//                         onToggleAll: (_, value) => widget.onToggleAll(value),
//                       ),
//                     ),
//                   )
//                 : Padding(
//                     padding: const EdgeInsets.all(8),
//                     child: MenuPermissionTable(
//                       menus: widget.menus,
//                       onPermissionChanged: widget.onPermissionChanged,
//                       onToggleAll: (_, value) => widget.onToggleAll(value),
//                     ),
//                   ),
//           ],
//         ],
//       ),
//     );
//   }
// }
