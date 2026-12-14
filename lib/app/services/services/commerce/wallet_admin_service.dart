// lib/app/services/services/commerce/wallet_admin_service.dart
// سرویس ادمین کیف پول — لیست‌ها، جزئیات، تعدیل (فقط از سرویس؛ §16).
// `OrgWalletService` همان دامنه را با رابطِ سرویس مشتری می‌دهد، تا صفحهٔ ولت
// برای مرکز/منطقه هم یک مسیر داده داشته باشد (§51/§52).

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_wallet_service.dart';

class WalletAdminService extends CommerceBaseService {
  static const _wallets = 'api/v1/wallet/admin/';
  static const _txns = 'api/v1/wallet/admin/transactions/';
  static const _scope = 'api/v1/wallet/admin/scope/';

  Future<Paged<WalletModel>> listWallets({
    int page = 1,
    String? status,
    String? q,
    String? sort,
    int? pageSize,
  }) async {
    try {
      final r = await dio.get(_wallets, queryParameters: {
        'page': page,
        if (status?.isNotEmpty ?? false) 'status': status,
        if (q?.isNotEmpty ?? false) 'q': q,
        if (sort?.isNotEmpty ?? false) 'sort': sort,
        // نام کلید کوئری با نام پارامتر فرق دارد؛ ?pageSize آن را عوض می‌کند.
        // ignore: use_null_aware_elements
        if (pageSize != null) 'page_size': pageSize,
      });
      return Paged.fromJson(r.data, WalletModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  /// مدیریت دارایی کاربران — نام + موجودی + اشتراک (اسکوپ نقش سمت سرور).
  Future<Paged<UserAssetModel>> listUserAssets({
    int page = 1,
    String? q,
    int? pageSize,
  }) async {
    try {
      final r = await dio.get('${_wallets}user-assets/', queryParameters: {
        'page': page,
        if (q?.isNotEmpty ?? false) 'q': q,
        // ignore: use_null_aware_elements
        if (pageSize != null) 'page_size': pageSize,
      });
      return Paged.fromJson(r.data, UserAssetModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<WalletTxModel>> listTransactions({
    int page = 1,
    int? walletId,
    String? category,
    String? type,
    String? status,
    String? referenceType,
    int? referenceId,
    String? dateFrom,
    String? dateTo,
    String? q,
    String? sort,
  }) async {
    try {
      final r = await dio.get(_txns, queryParameters: {
        'page': page,
        'wallet': ?walletId,
        if (category?.isNotEmpty ?? false) 'category': category,
        if (type?.isNotEmpty ?? false) 'type': type,
        if (status?.isNotEmpty ?? false) 'status': status,
        if (referenceType?.isNotEmpty ?? false) 'reference_type': referenceType,
        'reference_id': ?referenceId,
        if (dateFrom?.isNotEmpty ?? false) 'date_from': dateFrom,
        if (dateTo?.isNotEmpty ?? false) 'date_to': dateTo,
        if (q?.isNotEmpty ?? false) 'q': q,
        if (sort?.isNotEmpty ?? false) 'sort': sort,
      });
      return Paged.fromJson(r.data, WalletTxModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<WalletTxModel> transactionDetail(int id) async {
    try {
      final r = await dio.get('$_txns$id/');
      return WalletTxModel.fromJson(
        Map<String, dynamic>.from(unwrap(r) as Map),
      );
    } catch (e) {
      fail(e);
    }
  }

  /// خلاصه تجمیعی تراکنش‌ها (§74) — یک درخواست aggregate به‌جای چند شمارش.
  /// خروجی: {total, by_status, by_type, volume}
  Future<Map<String, dynamic>> transactionsSummary({
    int? walletId,
    String? category,
    String? type,
    String? status,
    String? dateFrom,
    String? dateTo,
    String? q,
  }) async {
    try {
      final r = await dio.get('${_txns}summary/', queryParameters: {
        'wallet': ?walletId,
        if (category?.isNotEmpty ?? false) 'category': category,
        if (type?.isNotEmpty ?? false) 'type': type,
        if (status?.isNotEmpty ?? false) 'status': status,
        if (dateFrom?.isNotEmpty ?? false) 'date_from': dateFrom,
        if (dateTo?.isNotEmpty ?? false) 'date_to': dateTo,
        if (q?.isNotEmpty ?? false) 'q': q,
      });
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  Future<Map<String, dynamic>> walletDetail(int id) async {
    try {
      final r = await dio.get('$_wallets$id/');
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  /// دامنهٔ «من و سازمان» — بک‌اند هم جمع را می‌دهد هم دامنه‌های مجاز (`targets`).
  Future<WalletScopeModel> scope({
    String mode = 'me',
    int? centerId,
    int? regionId,
  }) async {
    try {
      final r = await dio.get(_scope, queryParameters: {
        'mode': mode,
        'center_id': ?centerId,
        'region_id': ?regionId,
      });
      return WalletScopeModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// شارژ کیف‌پول مرکز/منطقه — همان مسیر سفارش+درگاهِ شارژ مشتری (§51).
  /// پاسخ مثل چک‌اوت است: `payment_id`/`payment_url` برای صفحهٔ انتظار پرداخت.
  Future<OrderPaymentResult> scopeTopup({
    required String ownerType,
    required int ownerId,
    required int amount,
  }) async {
    try {
      final r = await dio.post('${_scope}topup/', data: {
        'owner_type': ownerType,
        'owner_id': ownerId,
        'amount': amount,
      });
      return OrderPaymentResult.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// تعدیل دستی — amount مثبت=بستانکار، منفی=بدهکار؛ دلیل الزامی (§16/#61).
  /// idempotency_key از دیالوگ: retry همان گفت‌وگو مبلغ تکراری نمی‌سازد (§17).
  Future<WalletTxModel> adjust({
    required int walletId,
    required int amount,
    required String reason,
    required String idempotencyKey,
  }) async {
    try {
      final r = await dio.post('$_wallets' 'adjust/', data: {
        'wallet_id': walletId,
        'amount': amount,
        'reason': reason,
        'idempotency_key': idempotencyKey,
      });
      return WalletTxModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// تغییر وضعیت کیف پول (§69–§72) — active/blocked/closed.
  Future<Map<String, dynamic>> setStatus({
    required int walletId,
    required String status,
    required String reason,
  }) async {
    try {
      final r = await dio.post('$_wallets$walletId/status/',
          data: {'status': status, 'reason': reason});
      return Map<String, dynamic>.from(unwrap(r) as Map);
    } catch (e) {
      fail(e);
    }
  }

  /// بازگشت تراکنش (§9/#25) — اصلاح فقط با Reversal.
  Future<WalletTxModel> reverseTransaction({
    required int txId,
    required String reason,
  }) async {
    try {
      final r = await dio.post('$_txns$txId/reverse/',
          data: {'reason': reason});
      return WalletTxModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }
}

/// کیف‌پولِ یک سازمان (مرکز/منطقه) در رابطِ سرویس مشتری.
///
/// صفحهٔ ولت هیچ مسیر دومی نمی‌سازد (§51): همان `WalletProvider` با این
/// سرویس، دامنهٔ ادمین را از endpoint «من و سازمان» می‌خواند و شارژش را به
/// `scope/topup` می‌فرستد. سرور خودش گیت دامنه را می‌زند و ردیفِ نبودنی را
/// می‌سازد، پس برای سازمانِ تازه هم کیف‌پول صفر برمی‌گردد (§52/§53).
class OrgWalletService extends CustomerWalletService {
  OrgWalletService({
    required this.mode,
    required this.ownerId,
    WalletAdminService? admin,
  }) : _admin = admin ?? WalletAdminService();

  /// 'center' | 'region'
  final String mode;
  final int ownerId;
  final WalletAdminService _admin;

  /// شناسهٔ کیف‌پولی که `myWallet()` خوانده؛ فهرست تراکنش‌ها با آن فیلتر
  /// می‌شود، وگرنه `wallet/admin/transactions/` کل دامنه را می‌دهد.
  int? _walletId;

  Future<WalletModel> _loadWallet() async {
    final scope = await _admin.scope(
      mode: mode,
      centerId: mode == 'center' ? ownerId : null,
      regionId: mode == 'region' ? ownerId : null,
    );
    final wallet = scope.wallet!;
    _walletId = wallet.id;
    return wallet;
  }

  @override
  Future<WalletModel> myWallet() => _loadWallet();

  @override
  Future<Paged<WalletTxModel>> transactions({
    int page = 1,
    String? type,
    String? category,
    String? status,
    String? sort,
  }) async {
    final walletId = _walletId ?? (await _loadWallet()).id;
    return _admin.listTransactions(
      page: page,
      walletId: walletId,
      type: type,
      category: category,
      status: status,
      sort: sort,
    );
  }

  @override
  Future<OrderPaymentResult> topup({
    required int amount,
    String? coupon,
    String? returnUrl,
  }) =>
      _admin.scopeTopup(ownerType: mode, ownerId: ownerId, amount: amount);
}
