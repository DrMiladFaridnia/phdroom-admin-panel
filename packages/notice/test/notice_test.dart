import 'package:flutter_test/flutter_test.dart';
import 'package:notice/notice.dart';

class _FakeCrmRepository implements CrmRepository {
  @override
  Future<List<CrmTagData>> listTags({
    required int centerId,
    required int regionId,
    String? query,
  }) async =>
      [
        CrmTagData.fromJson({
          'id': 3,
          'name': query ?? 'vip',
          'color': '#112233',
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<CrmTagData> createTag(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      CrmTagData.fromJson({
        ...body,
        'id': 4,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<CrmTagData> getTag(
    int id, {
    required int centerId,
    required int regionId,
  }) async =>
      CrmTagData.fromJson({
        'id': id,
        'name': 'vip',
        'color': '',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<CrmTagData> patchTag(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      CrmTagData.fromJson({
        'id': id,
        'name': body['name'] ?? 'vip',
        'color': body['color'] ?? '',
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<void> deleteTag(
    int id, {
    required int centerId,
    required int regionId,
  }) async {}

  @override
  Future<List<CrmContactListData>> listLists({
    required int centerId,
    required int regionId,
    String? query,
  }) async =>
      [
        CrmContactListData.fromJson({
          'id': 8,
          'name': query ?? 'هیات علمی',
          'description': 'لیست آزمایشی',
          'member_refs': [
            {'customer_id': 12},
            {'user_id': 4},
          ],
          'tag_ids': [3, 5],
          'center_id': centerId,
          'region_id': regionId,
        }),
      ];

  @override
  Future<CrmContactListData> createList(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      CrmContactListData.fromJson({
        ...body,
        'id': 9,
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<CrmContactListData> getList(
    int id, {
    required int centerId,
    required int regionId,
  }) =>
      listLists(centerId: centerId, regionId: regionId).then((rows) => rows.single);

  @override
  Future<CrmContactListData> patchList(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      CrmContactListData.fromJson({
        'id': id,
        'name': body['name'] ?? 'هیات علمی',
        'description': body['description'] ?? '',
        'member_refs': body['member_refs'] ?? const [],
        'tag_ids': body['tag_ids'] ?? const [],
        'center_id': centerId,
        'region_id': regionId,
      });

  @override
  Future<void> deleteList(
    int id, {
    required int centerId,
    required int regionId,
  }) async {}
}

class _FakePreferenceRepository implements NotificationPreferenceRepository {
  @override
  Future<NotificationPreferenceData> getPreferences() async {
    return NotificationPreferenceData.fromJson({
      'push_enabled': true,
      'sound_enabled': false,
      'sms_enabled': true,
      'marketing_sms_enabled': false,
      'marketing_push_enabled': true,
      'quiet_hours_enabled': true,
      'quiet_hours_start': '22:00:00',
      'quiet_hours_end': '07:00:00',
      'unsubscribed_at': '2026-11-29T10:00:00Z',
      'modules': {'course': true, 'support': false},
      'updated_at': '2026-11-29T10:00:00Z',
    });
  }

  @override
  Future<NotificationPreferenceData> updatePreferences(
    Map<String, dynamic> body,
  ) async {
    return NotificationPreferenceData.fromJson({
      ...body,
      'unsubscribed_at': null,
      'updated_at': '2026-11-29T11:00:00Z',
    });
  }
}

void main() {
  test('fake repository lists CRM tags in scope', () async {
    final repo = _FakeCrmRepository();
    final tags = await repo.listTags(centerId: 10, regionId: 2, query: 'vip');
    expect(tags.single.name, 'vip');
    expect(tags.single.centerId, 10);
    expect(tags.single.regionId, 2);
    expect(tags.single.color, '#112233');
  });

  test('fake repository keeps contact list members and tags', () async {
    final repo = _FakeCrmRepository();
    final lists = await repo.listLists(centerId: 10, regionId: 2);
    final row = lists.single;
    expect(row.name, 'هیات علمی');
    expect(row.memberRefs, [
      {'customer_id': 12},
      {'user_id': 4},
    ]);
    expect(row.tagIds, [3, 5]);
    expect(row.centerId, 10);
  });

  test('fake repository returns preference quiet hours', () async {
    final repo = _FakePreferenceRepository();
    final pref = await repo.getPreferences();
    expect(pref.smsEnabled, isTrue);
    expect(pref.marketingSmsEnabled, isFalse);
    expect(pref.marketingPushEnabled, isTrue);
    expect(pref.quietHoursEnabled, isTrue);
    expect(pref.quietHoursStart, '22:00:00');
    expect(pref.quietHoursEnd, '07:00:00');
    expect(pref.unsubscribedAt, '2026-11-29T10:00:00Z');
    expect(pref.isUnsubscribed, isTrue);
    expect(pref.modules['support'], isFalse);
    expect(pref.toUpdateBody().containsKey('unsubscribed_at'), isFalse);
  });
}
