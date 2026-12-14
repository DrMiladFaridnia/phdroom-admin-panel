import 'package:consent/consent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/admin/features/consent/pages/consent_manage_view.dart';
import 'package:smart_admin_app/shared/_host/app/providers/providers.dart';
import 'package:provider/provider.dart' as legacy_provider;
import 'package:tenancy/tenancy.dart';

class _AllowAll implements ActionChecker {
  @override
  bool can(String code) => true;
}

class _FakeConsent implements ConsentRepository {
  @override
  Future<List<ConsentTemplateData>> listTemplates({
    required int centerId,
    required int regionId,
    String? code,
  }) async =>
      [
        ConsentTemplateData.fromJson({
          'id': 1,
          'code': 'referral',
          'title_fa': 'ارجاع',
          'body': 'متن',
          'version': 1,
          'is_active': true,
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<ConsentTemplateData> createTemplate(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ConsentTemplateData.fromJson({
        ...body,
        'id': 2,
        'version': 1,
        'is_active': true,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<ConsentTemplateData> publishNewVersion(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      ConsentTemplateData.fromJson({
        'id': id + 1,
        'code': 'referral',
        'title_fa': body['title_fa'] ?? 'x',
        'body': body['body'] ?? 'v2',
        'version': 2,
        'is_active': true,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<List<ConsentRecordData>> listMine() async => const [];

  @override
  Future<List<ConsentRecordData>> listClientRecords(
    int customerId, {
    required int centerId,
    required int regionId,
  }) async =>
      [
        ConsentRecordData.fromJson({
          'id': 10,
          'template': 1,
          'template_code': 'referral',
          'template_title_fa': 'ارجاع',
          'template_version': 1,
          'signed_body': 'متن',
          'subject_type': 'customer',
          'subject_id': customerId,
          'signer_customer': customerId,
          'signed_at': '2026-01-01T00:00:00Z',
          'otp_verified': true,
        }),
      ];

  @override
  Future<SignRequestResult> requestSign(Map<String, dynamic> body) async =>
      SignRequestResult.fromJson({
        'sign_token': 'tok',
        'phone_tail': '1234',
        'expires_in': 600,
      });

  @override
  Future<ConsentRecordData> confirmSign(Map<String, dynamic> body) async =>
      (await listClientRecords(1, centerId: 1, regionId: 1)).first;

  @override
  Future<ConsentRecordData> revoke(int recordId, {String reason = ''}) async =>
      (await listClientRecords(1, centerId: 1, regionId: 1)).first;

  @override
  Future<ConsentGateResult> check(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      const ConsentGateResult(allowed: true, reason: 'ok');

  @override
  Future<ClientConsentListResult> listClientConsents(
    int customerId, {
    required int centerId,
    required int regionId,
  }) async =>
      const ClientConsentListResult(items: [], pendingRequiredCount: 0);

  @override
  Future<ClientConsentData> sendForSignature({
    required int customerId,
    required int templateId,
    int? clinicalCaseId,
    required int centerId,
    required int regionId,
  }) async =>
      ClientConsentData.fromJson({
        'id': 1,
        'template': templateId,
        'template_code': 'referral',
        'template_title_fa': 'ارجاع',
        'template_body': 'متن',
        'template_version': 1,
        'customer': customerId,
        'status': 'pending',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<ClientConsentData> signInPerson({
    required int customerId,
    int? templateId,
    int? clientConsentId,
    int? clinicalCaseId,
    String notes = '',
    required int centerId,
    required int regionId,
  }) async =>
      ClientConsentData.fromJson({
        'id': clientConsentId ?? 1,
        'template': templateId ?? 1,
        'template_code': 'referral',
        'template_title_fa': 'ارجاع',
        'template_body': 'متن',
        'template_version': 1,
        'customer': customerId,
        'status': 'signed',
        'method': 'in_person',
        'signed_at': '2026-01-01T00:00:00Z',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<ClientConsentData> getClientConsent(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      ClientConsentData.fromJson({
        'id': id,
        'template': 1,
        'template_code': 'referral',
        'template_title_fa': 'ارجاع',
        'template_body': 'متن',
        'template_version': 1,
        'customer': 1,
        'status': 'pending',
        'center_id': centerId,
        'region_id': regionId,
      });
}

Widget _wrap({Size size = const Size(1200, 800)}) {
  final center = CenterProvider();
  center.setCenter(centerId: 1, regionId: 1);
  return ProviderScope(
    overrides: [
      actionCheckerProvider.overrideWithValue(_AllowAll()),
      consentRepositoryProvider.overrideWithValue(_FakeConsent()),
    ],
    child: legacy_provider.MultiProvider(
      providers: [
        legacy_provider.ChangeNotifierProvider(
          create: (_) => DynamicThemeProvider(),
        ),
        legacy_provider.ChangeNotifierProvider.value(value: center),
      ],
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size),
          child: const ConsentManageView(),
        ),
      ),
    ),
  );
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  testWidgets('consent manage desktop shows tabs and template', (tester) async {
    await tester.pumpWidget(_wrap());
    await _pumpFrames(tester);
    expect(find.text('قالب‌ها'), findsWidgets);
    expect(find.text('سوابق مراجع'), findsOneWidget);
    expect(find.text('امضا / ابطال'), findsOneWidget);
    expect(find.textContaining('ارجاع'), findsWidgets);
    expect(find.text('افزودن قالب'), findsOneWidget);
  });

  testWidgets('consent manage mobile width shows tabs', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_wrap(size: const Size(390, 844)));
    await _pumpFrames(tester);
    expect(find.text('سوابق مراجع'), findsOneWidget);
    expect(find.text('امضا / ابطال'), findsOneWidget);
  });
}
