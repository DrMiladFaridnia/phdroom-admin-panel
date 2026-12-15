// GHX-FIX2 · بارگذاری گزینه برای AdminOptionPicker از API موجود (بدون شناسه دستی).
import 'package:smart_admin_app/app/services/services/ghadir_education/ghadir_question_exam_service.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/api_list_payload.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

class GhadirOptionLoaders {
  GhadirOptionLoaders({GhadirQuestionExamService? exams})
      : _exams = exams ?? GhadirQuestionExamService();

  final GhadirQuestionExamService _exams;
  final _dio = ApiClient().dio;

  Future<List<TaxonomyOption>> courses({
    required int centerId,
    required int regionId,
    String query = '',
  }) async {
    final res = await _dio.get(
      '/course/courses/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final rows = apiListPayload(res.data);
    return [
      for (final r in rows)
        TaxonomyOption(
          value: '${r['id'] ?? ''}',
          label: '${r['title'] ?? 'دوره'}',
        ),
    ].where((o) => o.value.toString().isNotEmpty).toList();
  }

  Future<List<TaxonomyOption>> quizSyllabus({
    required int courseId,
    required int centerId,
    required int regionId,
    String query = '',
  }) async {
    final res = await _dio.get(
      '/course/courses/$courseId/syllabus/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
      },
    );
    final raw = res.data;
    final nodes = <Map<String, dynamic>>[];
    void collect(dynamic item) {
      if (item is Map) {
        final m = Map<String, dynamic>.from(item);
        nodes.add(m);
        final children = m['children'];
        if (children is List) {
          for (final c in children) {
            collect(c);
          }
        }
      }
    }

    if (raw is List) {
      for (final n in raw) {
        collect(n);
      }
    } else if (raw is Map && raw['results'] is List) {
      for (final n in raw['results'] as List) {
        collect(n);
      }
    }
    final q = query.trim();
    return [
      for (final n in nodes)
        if ('${n['type'] ?? ''}' == 'quiz')
          if (q.isEmpty || '${n['title'] ?? ''}'.contains(q))
            TaxonomyOption(
              value: '${n['id'] ?? ''}',
              label: '${n['title'] ?? 'آزمون'}',
            ),
    ].where((o) => o.value.toString().isNotEmpty).toList();
  }

  Future<List<TaxonomyOption>> questionBanks({
    required int centerId,
    required int regionId,
    String query = '',
  }) async {
    final rows = await _exams.listBanks(
      centerId: centerId,
      regionId: regionId,
    );
    final q = query.trim();
    return [
      for (final r in rows)
        if (q.isEmpty ||
            '${r['name'] ?? ''}'.contains(q) ||
            '${r['category'] ?? ''}'.contains(q))
          TaxonomyOption(
            value: '${r['id'] ?? ''}',
            label: '${r['name'] ?? 'بانک'}'
                '${(r['category'] ?? '').toString().isEmpty ? '' : ' · ${r['category']}'}',
          ),
    ].where((o) => o.value.toString().isNotEmpty).toList();
  }

  Future<List<TaxonomyOption>> bankQuestions({
    required Map<String, dynamic> bank,
    String query = '',
  }) async {
    final questions = (bank['questions'] is List)
        ? (bank['questions'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    final q = query.trim();
    return [
      for (final item in questions)
        if (q.isEmpty || '${item['prompt'] ?? ''}'.contains(q))
          TaxonomyOption(
            value: '${item['id'] ?? item['qid'] ?? item['key'] ?? ''}',
            label: '${item['prompt'] ?? 'سؤال'}',
          ),
    ].where((o) => o.value.toString().isNotEmpty).toList();
  }

  Future<List<TaxonomyOption>> organizations({
    required int centerId,
    required int regionId,
    String query = '',
  }) async {
    final res = await _dio.get(
      '/api/v1/organizations/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final rows = apiListPayload(res.data);
    return [
      for (final r in rows)
        TaxonomyOption(
          value: '${r['id'] ?? ''}',
          label: '${r['name'] ?? r['title'] ?? 'سازمان'}',
        ),
    ].where((o) => o.value.toString().isNotEmpty).toList();
  }

  Future<List<TaxonomyOption>> customers({
    required int centerId,
    required int regionId,
    String query = '',
  }) async {
    final res = await _dio.get(
      '/api/v1/profiles/clients/',
      queryParameters: {
        'center_id': centerId,
        'region_id': regionId,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final rows = apiListPayload(res.data);
    return [
      for (final r in rows)
        TaxonomyOption(
          value:
              '${r['customer_id'] ?? r['customerId'] ?? r['client_id'] ?? r['id'] ?? ''}',
          label: '${r['full_name'] ?? r['fullName'] ?? r['name'] ?? 'کاربر'}',
        ),
    ].where((o) => o.value.toString().isNotEmpty).toList();
  }
}

String ghadirStatusFa(String? raw) {
  return switch ((raw ?? '').trim()) {
    'pending' => 'در انتظار',
    'approved' => 'تأییدشده',
    'rejected' => 'ردشده',
    'draft' => 'پیش‌نویس',
    'published' => 'منتشرشده',
    'archived' => 'بایگانی',
    'open' => 'باز',
    'closed' => 'بسته',
    'assigned' => 'واگذارشده',
    'completed' => 'تمام',
    'active' => 'فعال',
    'inactive' => 'غیرفعال',
    'submitted' => 'ثبت‌شده',
    'reviewing' => 'در بررسی',
    'accepted' => 'پذیرفته',
    'paid' => 'پرداخت‌شده',
    'manager_approved' => 'تأیید مدیر',
    'requested' => 'درخواست‌شده',
    'finance_check' => 'تسویه مالی',
    'docs' => 'مدارک',
    'external_steps' => 'مراحل بیرونی',
    'review' => 'بررسی',
    'deficiencies' => 'نواقص',
    'done' => 'دانش‌آموخته',
    'deferred' => 'معلق',
    'present' => 'حاضر',
    'absent' => 'غایب',
    'primary' => 'اصلی',
    'assistant' => 'کمک‌مدرس',
    'mcq' => 'چندگزینه‌ای',
    'true_false' => 'صحیح/غلط',
    'short' => 'تشریحی',
    'easy' => 'آسان',
    'medium' => 'متوسط',
    'hard' => 'سخت',
    'academic' => 'تحصیلی',
    'stipend' => 'کمک‌هزینه',
    'tuition' => 'شهریه',
    'equipment' => 'تجهیزات',
    'other' => 'سایر',
    'annual' => 'استحقاقی',
    'hourly' => 'ساعتی',
    'sick' => 'استعلاجی',
    'graded' => 'نمره‌دهی‌شده',
    'terminated' => 'خاتمه',
    'applicant' => 'متقاضی',
    'cancelled' => 'لغوشده',
    'suspended' => 'معلق',
    'expired' => 'منقضی',
    'education' => 'تحصیلات',
    'experience' => 'سابقه',
    'publication' => 'انتشار',
    'specialty' => 'تخصص',
    'course_taught' => 'درس تدریس‌شده',
    'document' => 'مدرک',
    'cultural' => 'فرهنگی',
    'research' => 'پژوهشی',
    'presentation' => 'ارائه علمی',
    '' => '—',
    _ => raw!.trim(),
  };
}
