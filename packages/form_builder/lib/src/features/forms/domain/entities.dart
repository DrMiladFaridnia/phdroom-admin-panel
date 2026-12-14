class FormDefinitionData {
  const FormDefinitionData({
    required this.id,
    required this.code,
    required this.titleFa,
    required this.purpose,
    required this.version,
    required this.schema,
    required this.isActive,
    required this.status,
    required this.serviceId,
    required this.lockOnSubmit,
    required this.centerId,
    required this.regionId,
    this.shareToken,
  });

  final int id;
  final String code;
  final String titleFa;
  final String purpose;
  final int version;
  final Map<String, dynamic> schema;
  final bool isActive;
  final String status;
  final int? serviceId;
  final bool lockOnSubmit;
  final int centerId;
  final int regionId;
  final String? shareToken;

  factory FormDefinitionData.fromJson(Map<String, dynamic> json) {
    final rawSchema = json['schema'];
    Map<String, dynamic> schema;
    if (rawSchema is Map) {
      schema = Map<String, dynamic>.from(rawSchema);
    } else if (rawSchema is List) {
      schema = {'fields': rawSchema};
    } else {
      schema = const {'fields': <dynamic>[]};
    }
    return FormDefinitionData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: (json['code'] as String?) ?? '',
      titleFa: (json['title_fa'] as String?) ?? '',
      purpose: (json['purpose'] as String?) ?? 'other',
      version: (json['version'] as num?)?.toInt() ?? 1,
      schema: schema,
      isActive: json['is_active'] != false,
      status: (json['status'] as String?) ?? 'draft',
      serviceId: (json['service_id'] as num?)?.toInt(),
      lockOnSubmit: json['lock_on_submit'] != false,
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
      shareToken: _nonEmpty(json['share_token']),
    );
  }

  static String? _nonEmpty(dynamic raw) {
    if (raw == null) return null;
    final text = '$raw'.trim();
    return text.isEmpty ? null : text;
  }

  Map<String, dynamic> toCreateBody() => {
        'code': code,
        'title_fa': titleFa,
        'purpose': purpose,
        'schema': schema,
        'service_id': serviceId,
        'is_active': isActive,
        'lock_on_submit': lockOnSubmit,
      };
}

/// Progress plate for assigned assessment/form responses in the case workspace.
enum FormAssignmentProgress {
  /// Sent to the client; answers still empty.
  sent,

  /// Draft with at least one answer recorded.
  inProgress,

  /// Submitted or locked.
  completed,
}

class FormResponseData {
  const FormResponseData({
    required this.id,
    required this.formId,
    required this.formVersion,
    required this.schema,
    required this.subjectType,
    required this.subjectId,
    required this.answers,
    required this.status,
    required this.centerId,
    required this.regionId,
    this.formTitleFa = '',
    this.formPurpose = '',
    this.formShareToken,
    this.dueAt,
    this.score = const {},
    this.submittedAt,
    this.createdAt,
  });

  final int id;
  final int formId;
  final int formVersion;
  final String formTitleFa;
  final String formPurpose;
  final String? formShareToken;
  final Map<String, dynamic> schema;
  final String subjectType;
  final String subjectId;
  final Map<String, dynamic> answers;
  final String status;
  final String? dueAt;
  final Map<String, dynamic> score;
  final int centerId;
  final int regionId;
  final String? submittedAt;
  final String? createdAt;

  bool get isLocked => status == 'submitted' || status == 'locked';

  bool get hasAnswers => answers.values.any((v) {
        if (v == null) return false;
        if (v is String) return v.trim().isNotEmpty;
        if (v is Iterable) return v.isNotEmpty;
        if (v is Map) return v.isNotEmpty;
        return true;
      });

  FormAssignmentProgress get assignmentProgress {
    if (isLocked) return FormAssignmentProgress.completed;
    if (hasAnswers) return FormAssignmentProgress.inProgress;
    return FormAssignmentProgress.sent;
  }

  String get assignmentProgressLabelFa {
    switch (assignmentProgress) {
      case FormAssignmentProgress.sent:
        return 'ارسال‌شده';
      case FormAssignmentProgress.inProgress:
        return 'در حال تکمیل';
      case FormAssignmentProgress.completed:
        return 'تکمیل‌شده';
    }
  }

  double? get totalScore {
    final total = score['total'];
    if (total is num) return total.toDouble();
    final scales = score['scales'];
    if (scales is Map && scales['total'] is num) {
      return (scales['total'] as num).toDouble();
    }
    return null;
  }

  Map<String, double> get scoreScales {
    final out = <String, double>{};
    final scales = score['scales'];
    if (scales is Map) {
      for (final e in scales.entries) {
        if (e.key == 'total') continue;
        final v = e.value;
        if (v is num) out[e.key.toString()] = v.toDouble();
      }
    }
    for (final e in score.entries) {
      if (e.key == 'total' ||
          e.key == 'scales' ||
          e.key == 'item_scores' ||
          e.key == 'interpretation') {
        continue;
      }
      final v = e.value;
      if (v is num) out[e.key.toString()] = v.toDouble();
    }
    return out;
  }

  /// Scale → {label, text} from server-side interpretation bands.
  Map<String, ({String label, String text})> get interpretationBands {
    final raw = score['interpretation'];
    if (raw is! Map) return const {};
    final out = <String, ({String label, String text})>{};
    for (final e in raw.entries) {
      final v = e.value;
      if (v is! Map) continue;
      final label = '${v['label'] ?? ''}'.trim();
      final text = '${v['text'] ?? v['description'] ?? ''}'.trim();
      if (label.isEmpty && text.isEmpty) continue;
      out[e.key.toString()] = (label: label, text: text);
    }
    return out;
  }

  bool get hasScoringRules {
    final scoring = schema['scoring'];
    if (scoring is! Map) return false;
    return scoring['questions'] != null || scoring['scales'] != null;
  }

  factory FormResponseData.fromJson(Map<String, dynamic> json) {
    final rawSchema = json['schema'];
    final schema = rawSchema is Map
        ? Map<String, dynamic>.from(rawSchema)
        : <String, dynamic>{'fields': rawSchema is List ? rawSchema : const []};
    final rawAnswers = json['answers'];
    final answers = rawAnswers is Map
        ? Map<String, dynamic>.from(rawAnswers)
        : <String, dynamic>{};
    final rawScore = json['score'];
    final score = rawScore is Map
        ? Map<String, dynamic>.from(rawScore)
        : <String, dynamic>{};
    return FormResponseData(
      id: (json['id'] as num?)?.toInt() ?? 0,
      formId: (json['form'] as num?)?.toInt() ??
          (json['form_id'] as num?)?.toInt() ??
          0,
      formVersion: (json['form_version'] as num?)?.toInt() ?? 0,
      formTitleFa: (json['form_title_fa'] as String?) ?? '',
      formPurpose: (json['form_purpose'] as String?) ?? '',
      formShareToken: FormDefinitionData._nonEmpty(json['form_share_token']),
      schema: schema,
      subjectType: (json['subject_type'] as String?) ?? '',
      subjectId: '${json['subject_id'] ?? ''}',
      answers: answers,
      status: (json['status'] as String?) ?? 'draft',
      dueAt: json['due_at']?.toString(),
      score: score,
      centerId: (json['center_id'] as num?)?.toInt() ?? 0,
      regionId: (json['region_id'] as num?)?.toInt() ?? 0,
      submittedAt: json['submitted_at']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class FormShareLink {
  const FormShareLink({
    required this.shareToken,
    required this.sharePath,
    required this.apiPath,
  });

  final String shareToken;
  final String sharePath;
  final String apiPath;

  factory FormShareLink.fromJson(Map<String, dynamic> json) {
    final token = '${json['share_token'] ?? ''}'.trim();
    return FormShareLink(
      shareToken: token,
      sharePath: '${json['share_path'] ?? '/form-builder/public/$token'}',
      apiPath: '${json['api_path'] ?? '/api/v1/form-builder/public/$token/'}',
    );
  }
}

class PublicFormData {
  const PublicFormData({
    required this.titleFa,
    required this.purpose,
    required this.version,
    required this.schema,
  });

  final String titleFa;
  final String purpose;
  final int version;
  final Map<String, dynamic> schema;

  factory PublicFormData.fromJson(Map<String, dynamic> json) {
    final rawSchema = json['schema'];
    final schema = rawSchema is Map
        ? Map<String, dynamic>.from(rawSchema)
        : <String, dynamic>{
            'fields': rawSchema is List ? rawSchema : const <dynamic>[],
          };
    return PublicFormData(
      titleFa: (json['title_fa'] as String?) ?? '',
      purpose: (json['purpose'] as String?) ?? 'other',
      version: (json['version'] as num?)?.toInt() ?? 1,
      schema: schema,
    );
  }
}
