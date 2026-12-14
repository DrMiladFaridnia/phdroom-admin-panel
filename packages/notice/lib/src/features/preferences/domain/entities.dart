class NotificationPreferenceData {
  const NotificationPreferenceData({
    required this.pushEnabled,
    required this.soundEnabled,
    required this.smsEnabled,
    required this.marketingSmsEnabled,
    required this.marketingPushEnabled,
    required this.quietHoursEnabled,
    required this.modules,
    this.quietHoursStart,
    this.quietHoursEnd,
    this.unsubscribedAt,
    this.updatedAt,
  });

  final bool pushEnabled;
  final bool soundEnabled;
  final bool smsEnabled;
  final bool marketingSmsEnabled;
  final bool marketingPushEnabled;
  final bool quietHoursEnabled;
  final String? quietHoursStart;
  final String? quietHoursEnd;
  final String? unsubscribedAt;
  final Map<String, bool> modules;
  final String? updatedAt;

  bool get isUnsubscribed => unsubscribedAt != null && unsubscribedAt!.isNotEmpty;

  factory NotificationPreferenceData.fromJson(Map<String, dynamic> json) {
    return NotificationPreferenceData(
      pushEnabled: json['push_enabled'] != false,
      soundEnabled: json['sound_enabled'] != false,
      smsEnabled: json['sms_enabled'] != false,
      marketingSmsEnabled: json['marketing_sms_enabled'] != false,
      marketingPushEnabled: json['marketing_push_enabled'] != false,
      quietHoursEnabled: json['quiet_hours_enabled'] == true,
      quietHoursStart: _optionalText(json['quiet_hours_start']),
      quietHoursEnd: _optionalText(json['quiet_hours_end']),
      unsubscribedAt: _optionalText(json['unsubscribed_at']),
      modules: _modules(json['modules']),
      updatedAt: _optionalText(json['updated_at']),
    );
  }

  /// Writable fields only. `unsubscribed_at` and `updated_at` are read-only.
  Map<String, dynamic> toUpdateBody() => {
        'push_enabled': pushEnabled,
        'sound_enabled': soundEnabled,
        'sms_enabled': smsEnabled,
        'marketing_sms_enabled': marketingSmsEnabled,
        'marketing_push_enabled': marketingPushEnabled,
        'quiet_hours_enabled': quietHoursEnabled,
        'quiet_hours_start': quietHoursStart,
        'quiet_hours_end': quietHoursEnd,
        'modules': modules,
      };
}

String? _optionalText(dynamic value) {
  if (value == null) return null;
  final text = value.toString();
  if (text.isEmpty || text == 'null') return null;
  return text;
}

Map<String, bool> _modules(dynamic raw) {
  if (raw is! Map) return const {};
  return {
    for (final entry in raw.entries) '${entry.key}': entry.value == true,
  };
}
