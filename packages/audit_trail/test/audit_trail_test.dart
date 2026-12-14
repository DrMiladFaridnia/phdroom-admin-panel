import 'package:audit_trail/audit_trail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DataAccessLogEntry parses json', () {
    final e = DataAccessLogEntry.fromJson({
      'id': 1,
      'actor_type': 'staff',
      'module': 'profiles',
      'entity_type': 'ClientProfile',
      'entity_id': '9',
      'data_class': 'sensitive',
      'access_type': 'view',
      'created_at': '2026-01-01T10:00:00Z',
    });
    expect(e.actorType, 'staff');
    expect(AuditTrailStrings.actorFa(e.actorType), 'کارکنان');
    expect(AuditTrailStrings.entityTypeFa(e.entityType), 'مراجع');
  });

  test('SecurityEventEntry handled flag and details summary', () {
    final open = SecurityEventEntry.fromJson({
      'id': 2,
      'event_type': 'permission_denied',
      'severity': 'high',
      'actor_type': 'staff',
      'created_at': '2026-01-01T10:00:00Z',
      'details': {'message': 'ممنوع', 'user_id': 44},
    });
    expect(open.isHandled, isFalse);
    expect(AuditTrailStrings.eventTypeFa(open.eventType), 'دسترسی رد شد');
    final summary = AuditTrailStrings.detailsSummary(open.details);
    expect(summary.contains('ممنوع'), isTrue);
    expect(summary.contains('44'), isFalse);

    final done = SecurityEventEntry.fromJson({
      'id': 3,
      'event_type': 'auth_failure',
      'severity': 'low',
      'actor_type': 'customer',
      'created_at': '2026-01-01T10:00:00Z',
      'handled_at': '2026-01-02T10:00:00Z',
      'handled_by': 1,
      'details': {},
    });
    expect(done.isHandled, isTrue);
  });
}
