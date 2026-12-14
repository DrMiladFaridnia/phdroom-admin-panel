// lib/app/pages/customer/shop_admin/discounts_admin_issuance.dart
//
// صدور انبوه کوپن (§10.13): رشتهٔ صدور روی یک الگوی تخفیف، مخاطب با فیلترهای
// اعلام‌شده از بک‌اند (مرکز/منطقه/جنسیت/تاریخ ثبت‌نام/اشتراک فعال/…)، نمونهٔ
// تصادفی، پیش‌نمایش پیش از صادر کردن و ارسال پیامک + نمایش در اپ.
// همچنین رکوردهای مصرف تخفیف با «بازگرداندن به صاحبش» و «کد جایگزین».

import 'package:flutter/material.dart';

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
// نام این کلاس با نسخهٔ ویجت‌لایر یکی است؛ فقط ترجمهٔ پیام/کد از اینجا می‌آید.
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_error_handler.dart'
    as handler;
import 'package:smart_admin_app/app/services/services/commerce/discounts_admin_service.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_dialog_shell.dart';
import 'package:smart_admin_app/app/widgets/commerce_admin/admin_option_picker.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/admin_ui_kit.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/commerce_admin/commerce_admin_shared.dart';
import 'package:smart_admin_app/shared/_host/app/widgets/jalali_date_picker/jalali_date_time_picker_dialog.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';

final _issuanceService = DiscountsAdminService();

// ============================================================
// رشتهٔ صدور: ساخت → پیش‌نمایش → صدور → ارسال
// ============================================================
Future<void> showCouponBatchDialog(
  BuildContext context, {
  DiscountModel? discount,
  CouponBatchModel? batch,
}) {
  return showAdminDialog<void>(
    context,
    title: batch == null ? 'صدور انبوه کوپن' : 'رشتهٔ صدور · ${batch.title}',
    subtitle: discount != null
        ? 'کد «${discount.code}» الگوی کوپن‌های اختصاصی می‌شود'
        : 'مخاطب را انتخاب و پیش از صدور پیش‌نمایش بگیرید',
    icon: Icons.campaign_outlined,
    width: 760,
    height: 880,
    body: CouponBatchBody(discount: discount, batch: batch),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

/// بدنهٔ رشتهٔ صدور — هم در دیالوگ مستقل [showCouponBatchDialog] و هم به‌عنوان
/// گام دوم ویزارد «ایجاد تخفیف» (روی کوپن تازه‌ساخته) به کار می‌رود.
class CouponBatchBody extends StatefulWidget {
  const CouponBatchBody({super.key, this.discount, this.batch});

  final DiscountModel? discount;
  final CouponBatchModel? batch;

  @override
  State<CouponBatchBody> createState() => CouponBatchBodyState();
}

class CouponBatchBodyState extends State<CouponBatchBody> {
  final _title = TextEditingController();
  final _message = TextEditingController();
  final _sampleCount = TextEditingController();

  /// کنترلر متن فیلترهای بی‌منبع گزینه (int/text) — کلید → متن.
  final Map<String, TextEditingController> _textCtrls = {};

  List<AudienceFilter> _filters = const [];

  /// مقدار هر فیلتر: فهرست گزینه برای چندانتخابی، یک گزینه برای تک‌انتخابی،
  /// رشته برای bool، عدد/متن دستی، یا DateTime.
  final Map<String, dynamic> _aud = {};

  /// الگوی کوپن‌های این رشته — اول از همه گرفته می‌شود.
  TaxonomyOption? _pattern;

  bool _random = false;
  bool _sendSms = true;
  bool _sendInApp = true;

  CouponBatchModel? _batch;
  BatchPreviewModel? _preview;
  bool _busy = false;
  final ValueNotifier<bool> _busyNotifier = ValueNotifier<bool>(false);
  String _err = '';
  String _info = '';

  /// رشتهٔ ساخته‌شده قابل ویرایش نیست (بک‌اند PATCH ندارد) — فقط اقدام.
  bool get _locked => _batch != null;

  int? get _discountId {
    final v = _pattern?.value;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}');
  }

  @override
  void initState() {
    super.initState();
    final b = widget.batch;
    final d = widget.discount;
    if (b != null) {
      _batch = b;
      _title.text = b.title;
      _message.text = b.message;
      _sampleCount.text = b.sampleCount?.toString() ?? '';
      _random = b.randomSample;
      _sendSms = b.sendSms;
      _sendInApp = b.sendInApp;
      _aud.addAll(b.audience);
    } else {
      _title.text = 'صدور ${d?.title ?? ''}'.trim();
    }
    _pattern = _seedPattern(d, b);
    _loadVocabulary();
  }

  static TaxonomyOption? _seedPattern(DiscountModel? d, CouponBatchModel? b) {
    if (d != null) {
      return TaxonomyOption(value: d.id, label: _patternLabel(d.title, d.code));
    }
    if (b != null && b.discount != 0) {
      return TaxonomyOption(value: b.discount, label: b.discountTitle);
    }
    return null;
  }

  static String _patternLabel(String title, String code) =>
      code.isEmpty ? title : '$title · $code';

  @override
  void dispose() {
    for (final c in [_title, _message, _sampleCount, ..._textCtrls.values]) {
      c.dispose();
    }
    _busyNotifier.dispose();
    super.dispose();
  }

  Future<void> _loadVocabulary() async {
    try {
      final filters = await _issuanceService.audienceFilters();
      if (!mounted) return;
      for (final f in filters) {
        if (f.pickable) {
          _aud[f.key] = _seedPicked(f, _aud[f.key]);
        } else if (f.kind == 'int' || f.kind == 'text' || f.kind == 'ids') {
          _addRawCtrl(f.key);
        }
      }
      setState(() => _filters = filters);
    } on CommerceApiException catch (e) {
      if (mounted)
        setState(() => _err = handler.CommerceErrorHandler.messageFor(e));
    }
  }

  /// شناسه‌های ذخیره‌شدهٔ رشتهٔ پیشین به شکل گزینه درمی‌آیند؛ برچسبشان
  /// با همان جستجوی سرور کامل می‌شود.
  static dynamic _seedPicked(AudienceFilter f, dynamic stored) {
    if (f.kind != 'ids') {
      return stored == null || '$stored'.isEmpty
          ? null
          : TaxonomyOption(value: stored, label: '$stored');
    }
    return [
      for (final v in (stored is List ? stored : const []))
        TaxonomyOption(value: v, label: '$v'),
    ];
  }

  void _addRawCtrl(String key) {
    if (_textCtrls.containsKey(key)) return;
    final value = _aud[key];
    _textCtrls[key] = TextEditingController(
      text: value is List ? value.join('، ') : '${value ?? ''}',
    );
  }

  /// فهرست نتایج جستجوی الگو: فقط کوپن‌های کددار، با سرچ سمت سرور.
  Future<List<TaxonomyOption>> _loadPatterns(String q) async {
    final page = await _issuanceService.listDiscounts(q: q, couponsOnly: true);
    return [
      for (final d in page.results)
        TaxonomyOption(value: d.id, label: _patternLabel(d.title, d.code)),
    ];
  }

  Map<String, dynamic> _payload() {
    final audience = <String, dynamic>{};
    for (final f in _filters) {
      final picked = _aud[f.key];
      if (f.pickable) {
        if (picked is List && picked.isNotEmpty) {
          audience[f.key] = [for (final o in picked) o.value];
        } else if (picked is TaxonomyOption) {
          audience[f.key] = f.kind == 'int'
              ? (int.tryParse('${picked.value}') ?? picked.value)
              : picked.value;
        }
        continue;
      }
      switch (f.kind) {
        case 'bool':
          final v = picked;
          if (v == '1' || v == '0') audience[f.key] = v == '1';
          break;
        case 'int':
          final n = int.tryParse(_textCtrls[f.key]?.text.trim() ?? '');
          if (n != null) audience[f.key] = n;
          break;
        case 'date':
          final d = picked;
          if (d is DateTime) audience[f.key] = d.toUtc().toIso8601String();
          break;
        case 'ids':
          final ids = _splitIds(_textCtrls[f.key]?.text ?? '');
          if (ids.isNotEmpty) audience[f.key] = ids;
          break;
        default:
          final text = _textCtrls[f.key]?.text.trim() ?? '';
          if (text.isNotEmpty) audience[f.key] = text;
      }
    }
    return {
      'title': _title.text.trim(),
      'discount': _discountId,
      'audience': audience,
      'sample_count': int.tryParse(_sampleCount.text.trim()),
      'random_sample': _sampleCount.text.trim().isEmpty ? false : _random,
      'message': _sendSms ? _message.text.trim() : '',
      'send_sms': _sendSms,
      'send_in_app': _sendInApp,
    };
  }

  static List<String> _splitIds(String raw) => [
    for (final p in raw.replaceAll('،', ',').split(RegExp(r'[\s,]+')))
      if (p.trim().isNotEmpty) p.trim(),
  ];

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyNotifier.value = true;
      _err = '';
    });
    try {
      await action();
    } on CommerceApiException catch (e) {
      if (mounted)
        setState(() => _err = handler.CommerceErrorHandler.messageFor(e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _busyNotifier.value = false;
      }
    }
  }

  Future<void> _reload(int id) async {
    final fresh = await _issuanceService.batch(id);
    if (!mounted) return;
    setState(() {
      _batch = fresh;
      _info = '${fresh.issuedCount} کوپن · ${fresh.smsSentCount} پیامک';
    });
  }

  @override
  Widget build(BuildContext context) {
    final automatic = widget.discount?.isAutomatic ?? false;
    final b = _batch;
    final sampling = _sampleCount.text.trim().isNotEmpty;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (automatic)
            const KitNotice(
              title: 'تخفیف خودکار کوپن ندارد',
              message: 'برای رشتهٔ صدور، تخفیفی با کد بسازید.',
              icon: Icons.warning_amber_rounded,
            ),
          AdminOptionPicker(
            label: 'الگوی تخفیف (کوپن)',
            icon: Icons.local_offer_outlined,
            searchHint: 'جستجوی عنوان یا کد کوپن…',
            multiple: false,
            required: true,
            enabled: !_locked,
            selected: _pattern == null ? const [] : [_pattern!],
            load: _loadPatterns,
            onChanged: (rows) => setState(() {
              _pattern = rows.isEmpty ? null : rows.first;
              _err = '';
            }),
          ),
          const SizedBox(height: 12),
          KitTextField(
            controller: _title,
            label: 'عنوان رشته',
            icon: Icons.text_fields_rounded,
            required: true,
            enabled: !_locked,
          ),
          const SizedBox(height: 14),
          const KitFieldLabel('مخاطبان'),
          if (_filters.isEmpty && !_locked)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'در حال دریافت فهرست فیلترها…',
                style: TextStyle(fontFamily: DialogKit.font, fontSize: 12),
              ),
            ),
          for (final f in _filters)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _field(f),
            ),
          const SizedBox(height: 4),
          KitTextField(
            controller: _sampleCount,
            label: 'تعداد مخاطب',
            hint: 'خالی = همه',
            icon: Icons.numbers_outlined,
            keyboardType: TextInputType.number,
            enabled: !_locked,
            onChanged: (_) => setState(() {}),
          ),
          if (sampling)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _switchTile(
                'انتخاب تصادفی',
                _random,
                (v) => setState(() => _random = v),
                enabled: !_locked,
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 22,
            runSpacing: 10,
            children: [
              _switchTile(
                'ارسال پیامک',
                _sendSms,
                (v) => setState(() => _sendSms = v),
                enabled: !_locked,
              ),
              _switchTile(
                'نمایش در اپ مشتری',
                _sendInApp,
                (v) => setState(() => _sendInApp = v),
                enabled: !_locked,
              ),
            ],
          ),
          if (_sendSms) ...[
            const SizedBox(height: 12),
            KitTextField(
              controller: _message,
              label: 'متن پیامک',
              hint: 'خالی = پیش‌فرض · {code} و {title} جایگزین می‌شوند',
              icon: Icons.sms_outlined,
              maxLines: 2,
              enabled: !_locked,
            ),
          ],
          const SizedBox(height: 16),
          _actions(b, automatic),
          if (_preview != null) ...[
            const SizedBox(height: 16),
            _previewCard(_preview!),
          ],
          if (b != null) ...[const SizedBox(height: 12), _statusCard(b)],
          if (_err.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _err,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: DialogKit.required,
                ),
              ),
            ),
          if (_err.isEmpty && _info.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _info,
                style: const TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12.5,
                  color: AdminTokens.green,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _actions(CouponBatchModel? b, bool automatic) {
    if (b == null) {
      return AdminPrimaryButton(
        busy: _busyNotifier,
        label: 'ساخت رشته و پیش‌نمایش مخاطبان',
        enabled: !automatic && _discountId != null,
        onPressed: _createAndPreview,
      );
    }
    final issued = b.status == 'ISSUED';
    final cancelled = b.status == 'CANCELLED';
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        AdminButton(
          label: 'پیش‌نمایش مخاطبان',
          icon: Icons.visibility_outlined,
          kind: AdminButtonKind.ghost,
          onPressed: _previewOnly,
        ),
        if (!issued && !cancelled)
          AdminButton(label: 'صدور کوپن‌ها', onPressed: _issue),
        if (issued && b.sendSms)
          AdminButton(
            label: 'ارسال پیامک',
            icon: Icons.send_outlined,
            onPressed: _deliver,
          ),
        AdminButton(
          label: 'کوپن‌های این رشته',
          icon: Icons.people_outline_rounded,
          kind: AdminButtonKind.ghost,
          onPressed: () => showBatchGrantsDialog(context, b.id),
        ),
        if (!cancelled)
          AdminButton(
            label: 'لغو رشته',
            icon: Icons.close_rounded,
            kind: AdminButtonKind.ghost,
            onPressed: _cancel,
          ),
      ],
    );
  }

  Widget _field(AudienceFilter f) {
    if (f.pickable) {
      final value = _aud[f.key];
      return Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: AdminOptionPicker(
          label: f.label,
          icon: Icons.filter_alt_outlined,
          searchHint: 'جستجوی ${f.label}…',
          multiple: f.kind == 'ids',
          enabled: !_locked,
          selected: value is List
              ? value.cast<TaxonomyOption>()
              : value is TaxonomyOption
              ? [value]
              : const [],
          load: (q) => _issuanceService.audienceOptions(f.key, q: q),
          onChanged: (rows) => setState(
            () => _aud[f.key] = f.kind == 'ids'
                ? rows
                : (rows.isEmpty ? null : rows.first),
          ),
        ),
      );
    }
    switch (f.kind) {
      case 'bool':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KitFieldLabel(f.label),
            const SizedBox(height: 6),
            AdminDropdown<String>(
              value: '${_aud[f.key] ?? ''}',
              items: const [('', 'فرقی نمی‌کند'), ('1', 'بله'), ('0', 'خیر')],
              onChanged: (v) => setState(() => _aud[f.key] = v ?? ''),
            ),
          ],
        );
      case 'date':
        final d = _aud[f.key];
        return _dateTile(
          f.label,
          d is DateTime ? d : DateTime.tryParse('${d ?? ''}'),
          (picked) => setState(() => _aud[f.key] = picked),
        );
      case 'ids':
        return _textField(f, 'شناسه‌ها، با ویرگول', number: true);
      default:
        return _textField(
          f,
          f.kind == 'int' ? 'مثلاً ۱۴۰۴' : 'مقدار',
          number: f.kind == 'int',
        );
    }
  }

  Widget _textField(AudienceFilter f, String hint, {bool number = false}) {
    _addRawCtrl(f.key);
    return KitTextField(
      controller: _textCtrls[f.key]!,
      label: f.label,
      hint: hint,
      icon: Icons.tag_rounded,
      keyboardType: number ? TextInputType.number : null,
      ltr: true,
      enabled: !_locked,
    );
  }

  Widget _statusCard(CouponBatchModel b) => KitSectionCard(
    icon: Icons.flag_outlined,
    title: 'وضعیت رشته',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitDetailRow(
          label: 'وضعیت',
          value: CommerceStatusBadge(status: b.status),
        ),
        KitDetailRow(
          label: 'کوپن‌های صادرشده',
          value: Text(
            CommerceFormat.qty(b.issuedCount),
            style: const TextStyle(fontFamily: DialogKit.font, fontSize: 13),
          ),
        ),
        KitDetailRow(
          label: 'پیامک ارسال‌شده',
          value: Text(
            CommerceFormat.qty(b.smsSentCount),
            style: const TextStyle(fontFamily: DialogKit.font, fontSize: 13),
          ),
        ),
        for (final l in b.audienceLabel)
          KitDetailRow(
            label: l['label']?.toString() ?? '',
            value: Text(
              '${l['value']}',
              style: const TextStyle(fontFamily: DialogKit.font, fontSize: 13),
            ),
          ),
      ],
    ),
  );

  Widget _previewCard(BatchPreviewModel p) {
    final over = p.remainingCapacity != null && p.remainingCapacity! < p.total;
    return KitSectionCard(
      icon: Icons.groups_outlined,
      title: 'پیش‌نمایش مخاطبان',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KitDetailRow(
            label: 'مخاطبان',
            value: Text(
              CommerceFormat.qty(p.total),
              style: const TextStyle(fontFamily: DialogKit.font, fontSize: 13),
            ),
          ),
          KitDetailRow(
            label: 'صادرشده',
            value: Text(
              CommerceFormat.qty(p.alreadyIssued),
              style: const TextStyle(fontFamily: DialogKit.font, fontSize: 13),
            ),
          ),
          KitDetailRow(
            label: 'ظرفیت باقی',
            value: Text(
              p.remainingCapacity == null
                  ? 'بدون سقف'
                  : CommerceFormat.qty(p.remainingCapacity),
              style: const TextStyle(fontFamily: DialogKit.font, fontSize: 13),
            ),
          ),
          if (over)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6, horizontal: 14),
              child: Text(
                'ظرفیت تخفیف از تعداد مخاطب کمتر است؛ کوپن‌های اضافه صادر نمی‌شوند.',
                style: TextStyle(
                  fontFamily: DialogKit.font,
                  fontSize: 12,
                  color: DialogKit.required,
                ),
              ),
            ),
          for (final s in p.sample.take(8))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      (s['name']?.toString().isEmpty ?? true)
                          ? 'بی‌نام'
                          : s['name'].toString(),
                      style: const TextStyle(
                        fontFamily: DialogKit.font,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  Text(
                    '${s['phone']}',
                    style: const TextStyle(
                      fontFamily: DialogKit.font,
                      fontSize: 12,
                      color: DialogKit.muted,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _createAndPreview() => _run(() async {
    if (_pattern == null) {
      setState(() => _err = 'الگوی تخفیف را انتخاب کنید');
      return;
    }
    if (_title.text.trim().isEmpty) {
      setState(() => _err = 'عنوان رشتهٔ صدور الزامی است');
      return;
    }
    final created = await _issuanceService.createBatch(_payload());
    final preview = await _issuanceService.previewBatch(created.id);
    if (!mounted) return;
    setState(() {
      _batch = created;
      _preview = preview;
      _info = '${preview.total} مخاطب یافت شد';
    });
  });

  Future<void> _previewOnly() => _run(() async {
    final preview = await _issuanceService.previewBatch(_batch!.id);
    if (!mounted) return;
    setState(() {
      _preview = preview;
      _info = '${preview.total} مخاطب · ${preview.alreadyIssued} کوپن صادرشده';
    });
  });

  Future<void> _issue() => _run(() async {
    final r = await _issuanceService.issueBatch(_batch!.id);
    await _reload(_batch!.id);
    if (!mounted) return;
    setState(() {
      _preview = null;
      _info = '${r['created'] ?? 0} کوپن اختصاصی صادر شد';
    });
  });

  Future<void> _deliver() => _run(() async {
    final r = await _issuanceService.deliverBatch(_batch!.id);
    await _reload(_batch!.id);
    if (!mounted) return;
    setState(() => _info = '${r['sms_sent'] ?? 0} پیامک ارسال شد');
  });

  Future<void> _cancel() async {
    final batch = _batch!;
    final r = await showAdminConfirm(
      context,
      title: 'لغو رشتهٔ صدور',
      message:
          'رشتهٔ «${batch.title}» لغو شود؟ کوپن‌های صادرشده برای صاحبانشان می‌مانند.',
      confirmLabel: 'لغو کن',
      danger: true,
    );
    if (!r.confirmed) return;
    await _run(() async {
      await _issuanceService.cancelBatch(batch.id);
      await _reload(batch.id);
    });
  }

  Widget _dateTile(String label, DateTime? d, ValueChanged<DateTime> onPick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KitFieldLabel(label),
        InkWell(
          onTap: _locked
              ? null
              : () async {
                  final picked = await showDialog<DateTime>(
                    context: context,
                    builder: (_) => JalaliDateTimePickerDialog(
                      initial: d,
                      includeTime: false,
                    ),
                  );
                  if (picked != null) onPick(picked);
                },
          child: Container(
            height: DialogKit.inputHeight,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(DialogKit.fieldRadius),
              border: Border.all(color: DialogKit.inputBorder),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  size: 18,
                  color: AdminTokens.rowIcon,
                ),
                const SizedBox(width: 8),
                Text(
                  d == null ? 'انتخاب تاریخ' : CommerceFormat.date(d),
                  style: const TextStyle(
                    fontFamily: DialogKit.font,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _switchTile(
    String label,
    bool value,
    ValueChanged<bool> onChanged, {
    bool enabled = true,
  }) {
    return IgnorePointer(
      ignoring: !enabled,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          KitToggle(value: value, onChanged: onChanged),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(fontFamily: DialogKit.font, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// فهرست رشته‌های صدور
// ============================================================
Future<void> showCouponBatchesDialog(BuildContext context) {
  return showAdminDialog<void>(
    context,
    title: 'رشته‌های صدور کوپن',
    subtitle: 'هر رشته یک مخاطب‌گیری و یک مرحلهٔ ارسال است',
    icon: Icons.campaign_outlined,
    width: 720,
    height: 640,
    body: const _BatchListBody(),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _BatchListBody extends StatefulWidget {
  const _BatchListBody();

  @override
  State<_BatchListBody> createState() => _BatchListBodyState();
}

class _BatchListBodyState extends State<_BatchListBody> {
  List<CouponBatchModel> _rows = const [];
  bool _loading = true;
  String _err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = '';
    });
    try {
      final res = await _issuanceService.listBatches();
      if (!mounted) return;
      setState(() {
        _rows = res.results;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _err = handler.CommerceErrorHandler.messageFor(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_err.isNotEmpty) {
      return Center(
        child: Text(_err, style: const TextStyle(fontFamily: DialogKit.font)),
      );
    }
    if (_rows.isEmpty) {
      return const Center(
        child: Text(
          'هنوز رشته‌ای ساخته نشده است.',
          style: TextStyle(fontFamily: DialogKit.font, fontSize: 13),
        ),
      );
    }
    return AdminTableBox(
      minRowWidth: 760,
      columns: const [
        AdminColumn('عنوان رشته', flex: 3),
        AdminColumn('الگوی تخفیف', flex: 3),
        AdminColumn(
          'کوپن صادرشده',
          flex: 1,
          alignment: AlignmentDirectional.center,
        ),
        AdminColumn('پیامک', flex: 1, alignment: AlignmentDirectional.center),
        AdminColumn('وضعیت', flex: 2, alignment: AlignmentDirectional.center),
        AdminColumn('عملیات', flex: 2, alignment: AlignmentDirectional.center),
      ],
      rows: [
        for (final b in _rows)
          AdminRowData(
            onTap: () async {
              await showCouponBatchDialog(context, batch: b);
              _load();
            },
            mobile: [
              AdminMobileField('عنوان', b.title),
              AdminMobileField('وضعیت', CommerceStatusBadge(status: b.status)),
              AdminMobileField('الگو', b.discountTitle),
              AdminMobileField('کوپن', CommerceFormat.qty(b.issuedCount)),
              AdminMobileField('پیامک', CommerceFormat.qty(b.smsSentCount)),
            ],
            cells: [
              Text(
                b.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: adminCellStyle(bold: true),
              ),
              Text(
                b.discountTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: adminCellStyle(),
              ),
              Text(CommerceFormat.qty(b.issuedCount), style: adminCellStyle()),
              Text(CommerceFormat.qty(b.smsSentCount), style: adminCellStyle()),
              CommerceStatusBadge(status: b.status),
              AdminRowActionIcon(
                icon: Icons.visibility_outlined,
                tooltip: 'مشاهده',
                onTap: () async {
                  await showCouponBatchDialog(context, batch: b);
                  _load();
                },
              ),
            ],
          ),
      ],
    );
  }
}

// ============================================================
// کوپن‌های یک رشته
// ============================================================
Future<void> showBatchGrantsDialog(BuildContext context, int batchId) {
  return showAdminDialog<void>(
    context,
    title: 'کوپن‌های این رشته',
    subtitle: 'باطل‌سازی، کوپن را از دسترس خارج می‌کند',
    icon: Icons.confirmation_number_outlined,
    width: 640,
    height: 620,
    body: _GrantsBody(batchId: batchId),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _GrantsBody extends StatefulWidget {
  const _GrantsBody({required this.batchId});

  final int batchId;

  @override
  State<_GrantsBody> createState() => _GrantsBodyState();
}

class _GrantsBodyState extends State<_GrantsBody> {
  List<DiscountGrantModel> _rows = const [];
  bool _loading = true;
  String _err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = '';
    });
    try {
      final res = await _issuanceService.batchGrants(widget.batchId);
      if (!mounted) return;
      setState(() {
        _rows = res.results;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _err = handler.CommerceErrorHandler.messageFor(e);
      });
    }
  }

  Future<void> _revoke(DiscountGrantModel g) async {
    final r = await showAdminConfirm(
      context,
      title: 'باطل‌سازی کوپن',
      message: 'کد «${g.code}» برای ${g.owner} باطل شود؟',
      confirmLabel: 'باطل کن',
      danger: true,
    );
    if (!r.confirmed) return;
    try {
      await _issuanceService.revokeGrant(g.id);
      if (mounted) await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_err.isNotEmpty) {
      return Center(
        child: Text(_err, style: const TextStyle(fontFamily: DialogKit.font)),
      );
    }
    return ListView(
      children: [
        for (final g in _rows)
          ListTile(
            dense: true,
            title: AdminLtrText(
              g.code,
              style: const TextStyle(
                fontFamily: DialogKit.font,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              g.owner +
                  (g.replacementCode == null
                      ? ''
                      : ' · جایگزین: ${g.replacementCode}'),
              style: const TextStyle(fontFamily: DialogKit.font, fontSize: 12),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CommerceStatusBadge(status: g.status),
                if (g.status == 'ACTIVE')
                  IconButton(
                    onPressed: () => _revoke(g),
                    icon: const Icon(Icons.block_rounded, size: 18),
                    tooltip: 'باطل کردن',
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ============================================================
// مصرف تخفیف: بازگرداندن و کد جایگزین
// ============================================================
Future<void> showDiscountUsagesDialog(
  BuildContext context,
  DiscountModel discount,
) {
  return showAdminDialog<void>(
    context,
    title: 'مصرف‌های «${discount.title}»',
    subtitle: 'پرداخت ناموفق → همان کد را برگردانید یا کد تازه صادر کنید',
    icon: Icons.history_rounded,
    width: 860,
    height: 680,
    body: _UsagesBody(discount: discount),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

// ============================================================
// کوپن‌های یک نفر — «این نفر چه کوپنی به نامش است» (§10.13)
// ============================================================
Future<void> showPersonCouponsDialog(BuildContext context) {
  return showAdminDialog<void>(
    context,
    title: 'کوپن‌های یک نفر',
    subtitle:
        'نفر را جستجو کنید؛ کوپن‌های به‌نامش با اعتبار و وضعیت نمایش داده می‌شود',
    icon: Icons.person_search_outlined,
    width: 720,
    height: 660,
    body: const _PersonCouponsBody(),
    actions: [
      KitSecondaryButton(
        label: 'بستن',
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
}

class _PersonCouponsBody extends StatefulWidget {
  const _PersonCouponsBody();

  @override
  State<_PersonCouponsBody> createState() => _PersonCouponsBodyState();
}

class _PersonCouponsBodyState extends State<_PersonCouponsBody> {
  final TextEditingController _searchCtrl = TextEditingController();

  TaxonomyOption? _person;
  String _status = '';
  List<DiscountGrantModel> _rows = const [];
  int _page = 1;
  int _pages = 1;
  bool _loading = false;
  String _err = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = '';
    });
    try {
      final res = await _issuanceService.listGrants(
        page: _page,
        customerId: _person == null ? null : int.tryParse('${_person!.value}'),
        status: _status,
        q: _searchCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _rows = res.results;
        _pages = res.totalPages;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _err = handler.CommerceErrorHandler.messageFor(e);
      });
    }
  }

  void _reload() {
    _page = 1;
    _load();
  }

  Future<void> _revoke(DiscountGrantModel g) async {
    final r = await showAdminConfirm(
      context,
      title: 'باطل‌سازی کوپن',
      message: 'کد «${g.code}» برای ${g.owner} باطل شود؟',
      confirmLabel: 'باطل کن',
      danger: true,
      icon: Icons.block_rounded,
    );
    if (!r.confirmed) return;
    try {
      await _issuanceService.revokeGrant(g.id);
      if (mounted) await _load();
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: double.infinity,
          child: AdminOptionPicker(
            label: 'صاحب کوپن',
            icon: Icons.person_search_outlined,
            searchHint: 'جستجوی متقاضی با نام یا شمارهٔ همراه…',
            multiple: false,
            selected: _person == null ? const [] : [_person!],
            load: (q) => _issuanceService.audienceOptions('customer_ids', q: q),
            onChanged: (rows) {
              setState(() => _person = rows.isEmpty ? null : rows.first);
              _reload();
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: AdminSearchField(
                controller: _searchCtrl,
                hint: 'جستجو در کد یا نام/شمارهٔ صاحب کوپن…',
                onSubmitted: (_) => _reload(),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 150,
              child: AdminDropdown<String>(
                value: _status,
                items: const [
                  ('', 'همه وضعیت‌ها'),
                  ('ACTIVE', 'فعال'),
                  ('USED', 'مصرف‌شده'),
                  ('REVOKED', 'باطل‌شده'),
                ],
                onChanged: (v) {
                  setState(() => _status = v ?? '');
                  _reload();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child:
              !_loading &&
                  _rows.isEmpty &&
                  _person == null &&
                  _searchCtrl.text.trim().isEmpty
              ? const Center(
                  child: Text(
                    'برای دیدن کوپن‌ها یک نفر را انتخاب کنید یا جستجو کنید.',
                    style: TextStyle(fontFamily: DialogKit.font, fontSize: 13),
                  ),
                )
              : _loading
              ? const Center(child: CircularProgressIndicator())
              : _err.isNotEmpty
              ? Center(
                  child: Text(
                    _err,
                    style: const TextStyle(fontFamily: DialogKit.font),
                  ),
                )
              : _rows.isEmpty
              ? const Center(
                  child: Text(
                    'کوپنی به نام این نفر یافت نشد.',
                    style: TextStyle(fontFamily: DialogKit.font, fontSize: 13),
                  ),
                )
              : AdminTableBox(
                  minRowWidth: 760,
                  columns: const [
                    AdminColumn('کد', flex: 2),
                    AdminColumn('صاحب', flex: 3),
                    AdminColumn('الگوی تخفیف', flex: 3),
                    AdminColumn(
                      'اعتبار تا',
                      flex: 2,
                      alignment: AlignmentDirectional.centerEnd,
                    ),
                    AdminColumn(
                      'وضعیت',
                      flex: 2,
                      alignment: AlignmentDirectional.center,
                    ),
                    AdminColumn(
                      'عملیات',
                      flex: 2,
                      alignment: AlignmentDirectional.center,
                    ),
                  ],
                  rows: [
                    for (final g in _rows)
                      AdminRowData(
                        mobile: [
                          AdminMobileField(
                            'کد',
                            AdminLtrText(g.code, style: adminCellStyle()),
                          ),
                          AdminMobileField('صاحب', g.owner),
                          AdminMobileField(
                            'وضعیت',
                            CommerceStatusBadge(status: g.status),
                          ),
                          AdminMobileField('الگو', g.discountTitle),
                          AdminMobileField(
                            'اعتبار تا',
                            CommerceFormat.date(g.endsAt),
                          ),
                        ],
                        cells: [
                          AdminLtrText(
                            g.code,
                            style: adminCellStyle(
                              bold: true,
                              color: AdminTokens.blue,
                            ),
                          ),
                          Text(
                            g.owner,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: adminCellStyle(),
                          ),
                          Text(
                            g.discountTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: adminCellStyle(),
                          ),
                          Text(
                            CommerceFormat.date(g.endsAt),
                            style: adminCellStyle(),
                          ),
                          // Wrap: در ستون باریک به‌جای سرریز Row، برچسب
                          // «منقضی» زیر بج وضعیت می‌شیند.
                          Wrap(
                            spacing: 4,
                            runSpacing: 2,
                            alignment: WrapAlignment.center,
                            children: [
                              CommerceStatusBadge(status: g.status),
                              if (g.status == 'ACTIVE' && !g.isUsable)
                                const Text(
                                  'منقضی',
                                  style: TextStyle(
                                    fontFamily: DialogKit.font,
                                    fontSize: 11,
                                    color: AdminTokens.muted,
                                  ),
                                ),
                            ],
                          ),
                          if (g.isUsable)
                            AdminRowActionIcon(
                              icon: Icons.block_rounded,
                              tooltip: 'باطل کردن',
                              isDelete: true,
                              onTap: () => _revoke(g),
                            )
                          else
                            const SizedBox.shrink(),
                        ],
                      ),
                  ],
                ),
        ),
        if (_pages > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var p = 1; p <= _pages && p <= 6; p++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      onTap: () {
                        setState(() => _page = p);
                        _load();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p == _page
                              ? AdminTokens.bluePale
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: DialogKit.inputBorder),
                        ),
                        child: Text(
                          '$p',
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _UsagesBody extends StatefulWidget {
  const _UsagesBody({required this.discount});

  final DiscountModel discount;

  @override
  State<_UsagesBody> createState() => _UsagesBodyState();
}

class _UsagesBodyState extends State<_UsagesBody> {
  List<DiscountUsageModel> _rows = const [];
  int _page = 1;
  int _pages = 1;
  String _status = '';
  bool _loading = true;
  String _err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = '';
    });
    try {
      final res = await _issuanceService.listUsages(
        discountId: widget.discount.id,
        page: _page,
        status: _status,
      );
      if (!mounted) return;
      setState(() {
        _rows = res.results;
        _pages = res.totalPages;
        _loading = false;
      });
    } on CommerceApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _err = handler.CommerceErrorHandler.messageFor(e);
      });
    }
  }

  Future<void> _restore(DiscountUsageModel u) async {
    final r = await showAdminConfirm(
      context,
      title: 'بازگرداندن کوپن',
      message:
          'کد «${u.grantCode ?? 'عمومی'}» برای ${u.owner} دوباره قابل استفاده شود؟',
      confirmLabel: 'بازگردان',
      reasonLabel: 'یادداشت (اختیاری)',
      icon: Icons.undo_rounded,
    );
    if (!r.confirmed) return;
    try {
      await _issuanceService.restoreUsage(u.id, note: r.reason);
      if (mounted) await _load();
      if (mounted) {
        CommerceErrorHandler.showSuccess(context, 'تخفیف بازگردانده شد');
      }
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  Future<void> _reissue(DiscountUsageModel u) async {
    final r = await showAdminConfirm(
      context,
      title: 'کد جایگزین',
      message:
          'کد مصرف‌شده باطل می‌ماند و کد تازه‌ای به نام ${u.owner} صادر می‌شود.',
      confirmLabel: 'صادر کن',
      reasonLabel: 'یادداشت (اختیاری)',
      icon: Icons.cached_rounded,
    );
    if (!r.confirmed) return;
    try {
      final g = await _issuanceService.reissueUsage(u.id, note: r.reason);
      if (mounted) await _load();
      if (mounted) {
        CommerceErrorHandler.showSuccess(context, 'کد جایگزین: ${g.code}');
      }
    } on CommerceApiException catch (e) {
      if (mounted) CommerceErrorHandler.show(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              'وضعیت:',
              style: TextStyle(
                fontFamily: DialogKit.font,
                fontSize: 12.5,
                color: DialogKit.labelMuted,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 180,
              child: AdminDropdown<String>(
                value: _status,
                items: const [
                  ('', 'همه'),
                  ('ACTIVE', 'مؤثر'),
                  ('REVERSED', 'بازگردانده‌شده'),
                ],
                onChanged: (v) {
                  setState(() {
                    _status = v ?? '';
                    _page = 1;
                  });
                  _load();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _err.isNotEmpty
              ? Center(
                  child: Text(
                    _err,
                    style: const TextStyle(fontFamily: DialogKit.font),
                  ),
                )
              : _rows.isEmpty
              ? const Center(
                  child: Text(
                    'مصرفی ثبت نشده است.',
                    style: TextStyle(fontFamily: DialogKit.font, fontSize: 13),
                  ),
                )
              : ListView(
                  children: [
                    for (final u in _rows)
                      ListTile(
                        dense: true,
                        title: Text(
                          u.owner,
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          '${u.orderNumber.isEmpty ? '—' : u.orderNumber} · '
                          '${CommerceFormat.money(u.discountAmount)} · '
                          '${CommerceFormat.dateTime(u.usedAt)}'
                          '${u.restoreNote.isEmpty ? '' : ' · ${u.restoreNote}'}',
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 11.5,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (u.grantCode != null)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 6,
                                ),
                                child: AdminLtrText(
                                  u.grantCode!,
                                  style: const TextStyle(
                                    fontFamily: DialogKit.font,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            CommerceStatusBadge(status: u.status),
                            if (u.status == 'ACTIVE') ...[
                              IconButton(
                                onPressed: () => _restore(u),
                                icon: const Icon(Icons.undo_rounded, size: 18),
                                tooltip: 'بازگرداندن همان کد',
                              ),
                              IconButton(
                                onPressed: () => _reissue(u),
                                icon: const Icon(
                                  Icons.cached_rounded,
                                  size: 18,
                                ),
                                tooltip: 'کد جایگزین',
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        if (_pages > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var p = 1; p <= _pages && p <= 6; p++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      onTap: () {
                        setState(() => _page = p);
                        _load();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p == _page
                              ? AdminTokens.bluePale
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: DialogKit.inputBorder),
                        ),
                        child: Text(
                          '$p',
                          style: const TextStyle(
                            fontFamily: DialogKit.font,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
