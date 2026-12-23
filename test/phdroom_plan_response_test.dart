import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/services/services/commerce/subscription_admin_service.dart';

void main() {
  final plan = <String, dynamic>{
    'id': 42, 'code': 'PHDROOM_TEST', 'title': 'آزمایشی',
    'audience_type': 'REGION', 'is_active': true, 'is_public': true,
    'items': [
      {'id': 8, 'item_type': 'MODULE', 'module_code': 'course'},
    ],
  };

  test('already-unwrapped create/detail/update preserves plan and items', () {
    final decoded = decodeAdminPlanResponse(plan);
    expect(decoded.id, 42);
    expect(decoded.code, 'PHDROOM_TEST');
    expect(decoded.items.single.moduleCode, 'course');
  });

  test('enveloped response preserves plan and all items', () {
    final decoded = decodeAdminPlanResponse({'success': true, 'data': plan});
    expect(decoded.id, 42);
    expect(decoded.items, hasLength(1));
  });

  test('empty item list is valid for an entity', () {
    expect(decodeAdminPlanResponse({...plan, 'items': []}).id, 42);
  });

  test('malformed or list result cannot masquerade as saved plan', () {
    for (final raw in [null, [], {'items': []}, {'id': 0, 'code': 'test'}]) {
      expect(() => decodeAdminPlanResponse(raw), throwsFormatException);
    }
  });
}
