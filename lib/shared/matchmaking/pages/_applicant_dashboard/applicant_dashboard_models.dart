// مدل پاسخ GET /api/v1/dashboard/applicant/

Map<String, dynamic> _m(dynamic value) =>
    value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};

String _s(dynamic value, [String fallback = '']) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

int _i(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double _d(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

bool _b(dynamic value) => value == true || value == 1 || value == 'true';

List<T> _list<T>(dynamic raw, T Function(Map<String, dynamic>) map) =>
    (raw as List? ?? const [])
        .whereType<Map>()
        .map((e) => map(e.cast<String, dynamic>()))
        .toList(growable: false);

class ApplicantDashboardData {
  const ApplicantDashboardData({
    required this.header,
    required this.caseStatus,
    required this.selfKnowledge,
    required this.nextStep,
    required this.welcomeActions,
    required this.workflow,
    required this.currentStage,
    required this.nextAppointment,
    required this.assessments,
    required this.companion,
    required this.companions,
    required this.matchSuggestion,
    required this.storiesSection,
    required this.learning,
    required this.week,
    required this.featuredCourse,
    required this.toolbox,
    required this.workshop,
    required this.wallet,
    required this.requests,
    required this.guideFaq,
    required this.calendarButton,
  });

  final ApplicantHeader header;
  final ApplicantChip caseStatus;
  final ApplicantChip selfKnowledge;
  final ApplicantNextStep nextStep;
  final List<ApplicantAction> welcomeActions;
  final ApplicantWorkflow workflow;
  final ApplicantStageCard currentStage;
  final ApplicantAppointment nextAppointment;
  final ApplicantAssessments assessments;
  final ApplicantCompanion companion;
  final List<ApplicantCompanion> companions;
  final ApplicantMatch matchSuggestion;
  final ApplicantLink storiesSection;
  final ApplicantLearning learning;
  final ApplicantWeek week;
  final ApplicantCourse featuredCourse;
  final ApplicantToolbox toolbox;
  final ApplicantWorkshop workshop;
  final ApplicantWallet wallet;
  final ApplicantRequests requests;
  final ApplicantFaq guideFaq;
  final ApplicantAction calendarButton;

  factory ApplicantDashboardData.fromJson(Map<String, dynamic> json) {
    final actions = _list(json['welcome_actions'], ApplicantAction.fromJson);
    return ApplicantDashboardData(
      header: ApplicantHeader.fromJson(json['header']),
      caseStatus: ApplicantChip.fromJson(json['case_status']),
      selfKnowledge: ApplicantChip.fromJson(json['self_knowledge']),
      nextStep: ApplicantNextStep.fromJson(json['next_step']),
      welcomeActions: actions.isEmpty
          ? const [
              ApplicantAction(
                label: 'دیدن مسیر من',
                route: '/customer-dashboard/my-case',
              ),
              ApplicantAction(
                label: 'گفتگو با راهنما',
                route: '/customer-dashboard/support',
                style: 'ghost',
              ),
            ]
          : actions,
      workflow: ApplicantWorkflow.fromJson(json['workflow']),
      currentStage: ApplicantStageCard.fromJson(json['current_stage']),
      nextAppointment: ApplicantAppointment.fromJson(json['next_appointment']),
      assessments: ApplicantAssessments.fromJson(json['assessments']),
      companion: ApplicantCompanion.fromJson(json['companion']),
      companions: () {
        final parsed = _list(json['companions'], ApplicantCompanion.fromJson);
        if (parsed.isNotEmpty) return parsed;
        final single = ApplicantCompanion.fromJson(json['companion']);
        return [single];
      }(),
      matchSuggestion: ApplicantMatch.fromJson(json['match_suggestion']),
      storiesSection: ApplicantLink.fromJson(
        json['stories_section'],
        title: 'چند دقیقه برای خودت',
        label: 'همه روایت‌ها',
        route: '/stories',
      ),
      learning: ApplicantLearning.fromJson(json['learning']),
      week: ApplicantWeek.fromJson(json['week']),
      featuredCourse: ApplicantCourse.fromJson(json['featured_course']),
      toolbox: ApplicantToolbox.fromJson(json['toolbox']),
      workshop: ApplicantWorkshop.fromJson(json['workshop']),
      wallet: ApplicantWallet.fromJson(json['wallet']),
      requests: ApplicantRequests.fromJson(json['requests']),
      guideFaq: ApplicantFaq.fromJson(json['guide_faq']),
      calendarButton: ApplicantAction.fromJson(
        _m(json['calendar_button']).isEmpty
            ? const {
                'label': 'مشاهده برنامه',
                'route': '/customer-dashboard/meetings-calendar',
              }
            : json['calendar_button'],
      ),
    );
  }
}

class ApplicantHeader {
  const ApplicantHeader({
    required this.greeting,
    required this.subtitle,
    required this.heroTitle,
    required this.heroSubtitle,
    required this.breadcrumb,
    required this.membershipLabel,
    required this.caseLabel,
    required this.caseRoute,
  });

  final String greeting;
  final String subtitle;
  final String heroTitle;
  final String heroSubtitle;
  final List<String> breadcrumb;
  final String membershipLabel;
  final String caseLabel;
  final String caseRoute;

  factory ApplicantHeader.fromJson(dynamic raw) {
    final json = _m(raw);
    final crumbs = (json['breadcrumb'] as List? ?? const ['جانا', 'فضای شخصی من'])
        .map((e) => e.toString())
        .where((e) => e.trim().isNotEmpty)
        .toList(growable: false);
    return ApplicantHeader(
      greeting: _s(json['greeting'], 'سلام، خوش آمدی!'),
      subtitle: _s(
        json['subtitle'],
        'این‌جا مسیرت روشن است؛ با قدم‌های کوچک و انتخاب‌های آگاهانه.',
      ),
      heroTitle: _s(
        json['hero_title'],
        'آشنایی آگاهانه، از شناخت خودت شروع می‌شود',
      ),
      heroSubtitle: _s(
        json['hero_subtitle'],
        'جانا، قدم‌به‌قدم در این مسیر همراه توست.',
      ),
      breadcrumb: crumbs.isEmpty ? const ['جانا', 'فضای شخصی من'] : crumbs,
      membershipLabel: _s(json['membership_label']),
      caseLabel: _s(json['case_label'], 'پرونده من'),
      caseRoute: _s(json['case_route'], '/customer-dashboard/my-case'),
    );
  }
}

class ApplicantAction {
  const ApplicantAction({
    required this.label,
    this.route = '',
    this.style = 'solid',
  });

  final String label;
  final String route;
  final String style;

  factory ApplicantAction.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantAction(
      label: _s(json['label']),
      route: _s(json['route']),
      style: _s(json['style'], 'solid'),
    );
  }
}

class ApplicantChip {
  const ApplicantChip({
    required this.label,
    required this.detail,
    required this.route,
    required this.done,
  });

  final String label;
  final String detail;
  final String route;
  final bool done;

  factory ApplicantChip.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantChip(
      label: _s(json['label']),
      detail: _s(json['detail']),
      route: _s(json['route']),
      done: _b(json['done']),
    );
  }
}

class ApplicantNextStep {
  const ApplicantNextStep({
    required this.eyebrow,
    required this.title,
    required this.detail,
    required this.progress,
    required this.progressLabel,
    required this.durationLabel,
    required this.cta,
    required this.route,
    required this.empty,
  });

  final String eyebrow;
  final String title;
  final String detail;
  final double progress;
  final String progressLabel;
  final String durationLabel;
  final String cta;
  final String route;
  final bool empty;

  factory ApplicantNextStep.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantNextStep(
      eyebrow: _s(json['eyebrow'], 'مرحله بعدی تو'),
      title: _s(json['title'], 'مرحله بعدی مسیرت این‌جاست'),
      detail: _s(json['detail']),
      progress: _d(json['progress']),
      progressLabel: _s(json['progress_label']),
      durationLabel: _s(json['duration_label']),
      cta: _s(json['cta'], 'ادامه'),
      route: _s(json['route']),
      empty: _b(json['empty']),
    );
  }
}

class ApplicantWorkflow {
  const ApplicantWorkflow({
    required this.percent,
    required this.doneCount,
    required this.totalCount,
    required this.stages,
  });

  final int percent;
  final int doneCount;
  final int totalCount;
  final List<ApplicantStage> stages;

  factory ApplicantWorkflow.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantWorkflow(
      percent: _i(json['percent']),
      doneCount: _i(json['done_count']),
      totalCount: _i(json['total_count']),
      stages: _list(json['stages'], ApplicantStage.fromJson),
    );
  }
}

class ApplicantStage {
  const ApplicantStage({
    required this.key,
    required this.title,
    required this.detail,
    required this.state,
    required this.route,
    required this.cta,
  });

  final String key;
  final String title;
  final String detail;
  final String state;
  final String route;
  final String cta;

  bool get isDone => state == 'done';
  bool get isCurrent => state == 'current';

  factory ApplicantStage.fromJson(Map<String, dynamic> json) => ApplicantStage(
        key: _s(json['key']),
        title: _s(json['title']),
        detail: _s(json['detail']),
        state: _s(json['state'], 'locked'),
        route: _s(json['route']),
        cta: _s(json['cta']),
      );
}

class ApplicantStageCard {
  const ApplicantStageCard({
    required this.badge,
    required this.eyebrow,
    required this.title,
    required this.detail,
    required this.footnote,
    required this.cta,
    required this.route,
    required this.empty,
  });

  final String badge;
  final String eyebrow;
  final String title;
  final String detail;
  final String footnote;
  final String cta;
  final String route;
  final bool empty;

  factory ApplicantStageCard.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantStageCard(
      badge: _s(json['badge']),
      eyebrow: _s(json['eyebrow'], 'هر مرحله، با همراهی مرکز'),
      title: _s(json['title']),
      detail: _s(json['detail']),
      footnote: _s(json['footnote']),
      cta: _s(json['cta'], 'ادامه مرحله من'),
      route: _s(json['route']),
      empty: _b(json['empty']) || _s(json['title']).isEmpty,
    );
  }
}

class ApplicantAppointment {
  const ApplicantAppointment({
    required this.title,
    required this.badge,
    required this.day,
    required this.month,
    required this.sessionTitle,
    required this.consultant,
    required this.time,
    required this.footnote,
    required this.detail,
    required this.primaryCta,
    required this.primaryRoute,
    required this.secondaryCta,
    required this.secondaryRoute,
    required this.empty,
  });

  final String title;
  final String badge;
  final int day;
  final String month;
  final String sessionTitle;
  final String consultant;
  final String time;
  final String footnote;
  final String detail;
  final String primaryCta;
  final String primaryRoute;
  final String secondaryCta;
  final String secondaryRoute;
  final bool empty;

  factory ApplicantAppointment.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantAppointment(
      title: _s(json['title'], 'قرار بعدی تو'),
      badge: _s(json['badge']),
      day: _i(json['day']),
      month: _s(json['month']),
      sessionTitle: _s(json['session_title']),
      consultant: _s(json['consultant']),
      time: _s(json['time']),
      footnote: _s(json['footnote']),
      detail: _s(json['detail'], 'هنوز جلسه‌ای برایت زمان‌بندی نشده.'),
      primaryCta: _s(json['primary_cta'], 'تقویم جلسات'),
      primaryRoute: _s(
        json['primary_route'],
        '/customer-dashboard/meetings-calendar',
      ),
      secondaryCta: _s(json['secondary_cta']),
      secondaryRoute: _s(json['secondary_route']),
      empty: _b(json['empty']) || _s(json['session_title']).isEmpty,
    );
  }
}

class ApplicantAssessments {
  const ApplicantAssessments({
    required this.title,
    required this.viewAllLabel,
    required this.viewAllRoute,
    required this.items,
  });

  final String title;
  final String viewAllLabel;
  final String viewAllRoute;
  final List<ApplicantAssessmentItem> items;

  factory ApplicantAssessments.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantAssessments(
      title: _s(json['title'], 'آزمون‌های شخصیت'),
      viewAllLabel: _s(json['view_all_label'], 'مشاهده همه'),
      viewAllRoute: _s(json['view_all_route'], '/personality-tests/exams'),
      items: _list(json['items'], ApplicantAssessmentItem.fromJson),
    );
  }
}

class ApplicantAssessmentItem {
  const ApplicantAssessmentItem({
    required this.title,
    required this.status,
    required this.tone,
    required this.icon,
    required this.route,
    required this.done,
  });

  final String title;
  final String status;
  final String tone;
  final String icon;
  final String route;
  final bool done;

  factory ApplicantAssessmentItem.fromJson(Map<String, dynamic> json) =>
      ApplicantAssessmentItem(
        title: _s(json['title']),
        status: _s(json['status']),
        tone: _s(json['tone'], 'peach'),
        icon: _s(json['icon'], 'quiz'),
        route: _s(json['route']),
        done: _b(json['done']),
      );
}

class ApplicantCompanion {
  const ApplicantCompanion({
    required this.title,
    required this.badge,
    required this.sender,
    required this.senderMeta,
    required this.body,
    required this.viewAllLabel,
    required this.viewAllRoute,
    required this.cta,
    required this.route,
    required this.empty,
    this.key = '',
    this.tone = 'teal',
  });

  final String key;
  final String title;
  final String badge;
  final String sender;
  final String senderMeta;
  final String body;
  final String viewAllLabel;
  final String viewAllRoute;
  final String cta;
  final String route;
  final bool empty;
  final String tone;

  factory ApplicantCompanion.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantCompanion(
      key: _s(json['key']),
      title: _s(json['title'], 'همراه پرونده تو'),
      badge: _s(json['badge']),
      sender: _s(json['sender'], 'پیام راهنمای جانا'),
      senderMeta: _s(json['sender_meta']),
      body: _s(json['body']),
      viewAllLabel: _s(json['view_all_label'], 'مشاهده همه پیام‌ها'),
      viewAllRoute: _s(json['view_all_route'], '/customer-dashboard/support'),
      cta: _s(json['cta'], 'گفت‌وگو با همراه من'),
      route: _s(json['route'], '/customer-dashboard/support'),
      empty: _b(json['empty']) || _s(json['body']).isEmpty,
      tone: _s(json['tone'], 'teal'),
    );
  }
}

class ApplicantMatch {
  const ApplicantMatch({
    required this.title,
    required this.badge,
    required this.headline,
    required this.body,
    required this.cta,
    required this.route,
    required this.empty,
    this.hasIntroduction = false,
  });

  final String title;
  final String badge;
  final String headline;
  final String body;
  final String cta;
  final String route;
  final bool empty;
  final bool hasIntroduction;

  factory ApplicantMatch.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantMatch(
      title: _s(json['title'], 'پیشنهاد آشنایی'),
      badge: _s(json['badge'], 'پس از ارزیابی'),
      headline: _s(
        json['headline'],
        'برای یک پیشنهاد دقیق‌تر، اولویت‌هایت را مرور کن.',
      ),
      body: _s(
        json['body'],
        'پس از تکمیل ارزیابی و تأیید مشاور، پیشنهاد آشنایی در این بخش نمایش داده می‌شود.',
      ),
      cta: _s(json['cta']),
      route: _s(json['route']),
      empty: json.isEmpty || _b(json['empty']),
      hasIntroduction: _b(json['has_introduction']),
    );
  }
}

class ApplicantLink {
  const ApplicantLink({
    required this.title,
    required this.label,
    required this.route,
  });

  final String title;
  final String label;
  final String route;

  factory ApplicantLink.fromJson(
    dynamic raw, {
    required String title,
    required String label,
    required String route,
  }) {
    final json = _m(raw);
    return ApplicantLink(
      title: _s(json['title'], title),
      label: _s(json['view_all_label'], label),
      route: _s(json['view_all_route'], route),
    );
  }
}

class ApplicantLearning {
  const ApplicantLearning({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  factory ApplicantLearning.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantLearning(
      title: _s(json['title'], 'زمانی برای یادگیری و رشد'),
      subtitle: _s(
        json['subtitle'],
        'ادامه خانه من؛ آموزش، برنامه شخصی و پیگیری درخواست‌ها',
      ),
    );
  }
}

class ApplicantWeek {
  const ApplicantWeek({
    required this.title,
    required this.monthLabel,
    required this.days,
    required this.events,
    required this.emptyLabel,
  });

  final String title;
  final String monthLabel;
  final List<ApplicantWeekDay> days;
  final List<ApplicantWeekEvent> events;
  final String emptyLabel;

  factory ApplicantWeek.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantWeek(
      title: _s(json['title'], 'این هفته من'),
      monthLabel: _s(json['month_label']),
      days: _list(json['days'], ApplicantWeekDay.fromJson),
      events: _list(json['events'], ApplicantWeekEvent.fromJson),
      emptyLabel: _s(json['empty_label'], 'این هفته قرار یا جلسه‌ای نداری.'),
    );
  }
}

class ApplicantWeekDay {
  const ApplicantWeekDay({
    required this.label,
    required this.day,
    required this.active,
    required this.hasEvent,
  });

  final String label;
  final int day;
  final bool active;
  final bool hasEvent;

  factory ApplicantWeekDay.fromJson(Map<String, dynamic> json) =>
      ApplicantWeekDay(
        label: _s(json['label']),
        day: _i(json['day']),
        active: _b(json['active']),
        hasEvent: _b(json['has_event']),
      );
}

class ApplicantWeekEvent {
  const ApplicantWeekEvent({
    required this.time,
    required this.title,
    required this.meta,
    required this.route,
  });

  final String time;
  final String title;
  final String meta;
  final String route;

  factory ApplicantWeekEvent.fromJson(Map<String, dynamic> json) =>
      ApplicantWeekEvent(
        time: _s(json['time']),
        title: _s(json['title']),
        meta: _s(json['meta']),
        route: _s(json['route']),
      );
}

class ApplicantCourse {
  const ApplicantCourse({
    required this.eyebrow,
    required this.title,
    required this.meta,
    required this.done,
    required this.total,
    required this.percent,
    required this.caption,
    required this.cta,
    required this.route,
    required this.allLabel,
    required this.allRoute,
    required this.empty,
  });

  final String eyebrow;
  final String title;
  final String meta;
  final int done;
  final int total;
  final int percent;
  final String caption;
  final String cta;
  final String route;
  final String allLabel;
  final String allRoute;
  final bool empty;

  factory ApplicantCourse.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantCourse(
      eyebrow: _s(json['eyebrow'], 'دوره تخصیص‌یافته'),
      title: _s(json['title'], 'هنوز دوره‌ای به تو تخصیص داده نشده'),
      meta: _s(json['meta']),
      done: _i(json['done']),
      total: _i(json['total']),
      percent: _i(json['percent']),
      caption: _s(json['caption']),
      cta: _s(json['cta'], 'همه آموزش‌های من'),
      route: _s(json['route'], '/customer-dashboard/my-courses-exams'),
      allLabel: _s(json['all_label'], 'همه آموزش‌های من'),
      allRoute: _s(json['all_route'], '/customer-dashboard/courses'),
      empty: _b(json['empty']),
    );
  }
}

class ApplicantToolbox {
  const ApplicantToolbox({required this.title, required this.items});

  final String title;
  final List<ApplicantTool> items;

  factory ApplicantToolbox.fromJson(dynamic raw) {
    final json = _m(raw);
    final items = _list(json['items'], ApplicantTool.fromJson);
    return ApplicantToolbox(
      title: _s(json['title'], 'جعبه‌ابزار آشنایی'),
      items: items.isEmpty
          ? const [
              ApplicantTool(
                title: 'سؤال‌های جلسه',
                icon: 'help',
                route: '/customer-dashboard/meetings-calendar',
              ),
              ApplicantTool(
                title: 'اولویت‌های من',
                icon: 'tune',
                route: '/customer-dashboard/my-case',
              ),
              ApplicantTool(
                title: 'یادداشت‌هایم',
                icon: 'note',
                route: '/customer-dashboard/profile',
              ),
              ApplicantTool(
                title: 'ذخیره‌شده‌ها',
                icon: 'bookmark',
                route: '/customer-dashboard/saved',
              ),
            ]
          : items,
    );
  }
}

class ApplicantTool {
  const ApplicantTool({
    required this.title,
    required this.icon,
    required this.route,
  });

  final String title;
  final String icon;
  final String route;

  factory ApplicantTool.fromJson(Map<String, dynamic> json) => ApplicantTool(
        title: _s(json['title']),
        icon: _s(json['icon'], 'tune'),
        route: _s(json['route']),
      );
}

class ApplicantWorkshop {
  const ApplicantWorkshop({
    required this.badge,
    required this.title,
    required this.detail,
    required this.cta,
    required this.route,
    required this.empty,
  });

  final String badge;
  final String title;
  final String detail;
  final String cta;
  final String route;
  final bool empty;

  factory ApplicantWorkshop.fromJson(dynamic raw) {
    final json = _m(raw);
    return ApplicantWorkshop(
      badge: _s(json['badge'], 'آزمون مشاور'),
      title: _s(json['title'], 'هنوز آزمونی از طرف مشاور تخصیص داده نشده'),
      detail: _s(
        json['detail'],
        'هر وقت مشاور آزمونی برایت بگذارد، همین‌جا می‌آید.',
      ),
      cta: _s(json['cta'], 'آزمون‌های شخصیت من'),
      route: _s(json['route'], '/personality-tests/exams'),
      empty: _b(json['empty']),
    );
  }
}

class ApplicantWallet {
  const ApplicantWallet({
    required this.title,
    required this.badge,
    required this.balance,
    required this.balanceLabel,
    required this.daysLeft,
    required this.daysLabel,
    required this.chargeLabel,
    required this.chargeRoute,
    required this.manageLabel,
    required this.manageRoute,
  });

  final String title;
  final String badge;
  final int balance;
  final String balanceLabel;
  final int? daysLeft;
  final String daysLabel;
  final String chargeLabel;
  final String chargeRoute;
  final String manageLabel;
  final String manageRoute;

  factory ApplicantWallet.fromJson(dynamic raw) {
    final json = _m(raw);
    final rawDays = json['days_left'];
    return ApplicantWallet(
      title: _s(json['title'], 'اشتراک و کیف پول'),
      badge: _s(json['badge']),
      balance: _i(json['balance']),
      balanceLabel: _s(json['balance_label'], 'تومان موجودی'),
      daysLeft: rawDays == null ? null : _i(rawDays),
      daysLabel: _s(json['days_label'], 'روز از اعتبار عضویت باقی مانده'),
      chargeLabel: _s(json['charge_label'], 'شارژ کیف پول'),
      chargeRoute: _s(json['charge_route'], '/customer-dashboard/wallet'),
      manageLabel: _s(json['manage_label'], 'مدیریت اشتراک'),
      manageRoute: _s(
        json['manage_route'],
        '/customer-dashboard/subscriptions',
      ),
    );
  }
}

class ApplicantRequests {
  const ApplicantRequests({
    required this.title,
    required this.viewAllLabel,
    required this.viewAllRoute,
    required this.columns,
    required this.rows,
    required this.footnote,
    required this.emptyLabel,
  });

  final String title;
  final String viewAllLabel;
  final String viewAllRoute;
  final List<String> columns;
  final List<ApplicantRequestRow> rows;
  final String footnote;
  final String emptyLabel;

  factory ApplicantRequests.fromJson(dynamic raw) {
    final json = _m(raw);
    final columns = (json['columns'] as List? ??
            const ['موضوع درخواست', 'وضعیت', 'زمان / اقدام بعدی'])
        .map((e) => e.toString())
        .toList(growable: false);
    return ApplicantRequests(
      title: _s(json['title'], 'درخواست‌ها و پیگیری‌ها'),
      viewAllLabel: _s(json['view_all_label'], 'مشاهده همه'),
      viewAllRoute: _s(json['view_all_route'], '/customer-dashboard/my-case'),
      columns: columns.length >= 3
          ? columns
          : const ['موضوع درخواست', 'وضعیت', 'زمان / اقدام بعدی'],
      rows: _list(json['rows'], ApplicantRequestRow.fromJson),
      footnote: _s(json['footnote'], 'وضعیت هر درخواست، همین‌جا به‌روز می‌شود.'),
      emptyLabel: _s(json['empty_label'], 'درخواستی برای پیگیری نداری.'),
    );
  }
}

class ApplicantRequestRow {
  const ApplicantRequestRow({
    required this.title,
    required this.status,
    required this.tone,
    required this.when,
    required this.route,
  });

  final String title;
  final String status;
  final String tone;
  final String when;
  final String route;

  factory ApplicantRequestRow.fromJson(Map<String, dynamic> json) =>
      ApplicantRequestRow(
        title: _s(json['title']),
        status: _s(json['status']),
        tone: _s(json['tone'], 'muted'),
        when: _s(json['when']),
        route: _s(json['route']),
      );
}

class ApplicantFaq {
  const ApplicantFaq({
    required this.title,
    required this.items,
    required this.linkLabel,
    required this.linkRoute,
  });

  final String title;
  final List<ApplicantFaqItem> items;
  final String linkLabel;
  final String linkRoute;

  factory ApplicantFaq.fromJson(dynamic raw) {
    final json = _m(raw);
    final items = _list(json['items'], ApplicantFaqItem.fromJson);
    return ApplicantFaq(
      title: _s(json['title'], 'راهنمای مسیر تو'),
      items: items.isEmpty
          ? const [
              ApplicantFaqItem(
                question: 'پیشنهاد آشنایی چه زمانی نمایش داده می‌شود؟',
                answer:
                    'پس از تکمیل ارزیابی‌ها و تأیید مشاور، پیشنهاد مناسب با پرونده‌ات در خانه من قرار می‌گیرد.',
              ),
              ApplicantFaqItem(
                question: 'چه کسانی به اطلاعات من دسترسی دارند؟',
                answer:
                    'فقط خودت، همراه پرونده و کارشناسانی که مرکز برای همین پرونده در مسیرت گذاشته است.',
              ),
            ]
          : items,
      linkLabel: _s(json['link_label'], 'مرکز راهنما'),
      linkRoute: _s(json['link_route'], '/customer-dashboard/support'),
    );
  }
}

class ApplicantFaqItem {
  const ApplicantFaqItem({required this.question, required this.answer});

  final String question;
  final String answer;

  factory ApplicantFaqItem.fromJson(Map<String, dynamic> json) =>
      ApplicantFaqItem(
        question: _s(json['question']),
        answer: _s(json['answer']),
      );
}
