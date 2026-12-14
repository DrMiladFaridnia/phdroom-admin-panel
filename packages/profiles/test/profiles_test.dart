import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profiles/profiles.dart';
import 'package:tenancy/tenancy.dart';

class _AllowChecker implements ActionChecker {
  _AllowChecker(this._codes);
  final Set<String> _codes;
  @override
  bool can(String code) => _codes.contains(code);
}

void main() {
  test('ClientSummary.fromJson', () {
    final c = ClientSummary.fromJson({
      'id': 1,
      'client_id': 2,
      'full_name': 'Ali',
      'status': 'active',
    });
    expect(c.clientId, 2);
    expect(c.fullName, 'Ali');
  });

  test('action codes via ActionChecker only', () {
    final container = ProviderContainer(
      overrides: [
        actionCheckerProvider.overrideWithValue(
          _AllowChecker({ProfilesActions.viewClients}),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(canViewClientsProvider), isTrue);
    expect(container.read(canManageClientsProvider), isFalse);
  });

  test('createInvitation reads ResponseInterceptor-unwrapped map', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 201,
              data: {
                'id': 9,
                'target_type': 'client',
                'expires_at': '2099-01-01T00:00:00Z',
                'used_count': 0,
                'max_uses': 1,
                'code': 'ABCD1234',
              },
            ),
          );
        },
      ),
    );
    final repo = ProfilesApiRepository(dio);
    final created = await repo.createInvitation(
      {'target_type': 'client'},
      centerId: 46,
      regionId: 34,
    );
    expect(created.id, 9);
    expect(created.rawCode, 'ABCD1234');
  });

  test('listStudentBank passes filters and maps dossier fields', () async {
    late Map<String, dynamic> seenQuery;
    final dio = Dio(BaseOptions(baseUrl: 'http://test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          seenQuery = Map<String, dynamic>.from(options.queryParameters);
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'results': [
                  {
                    'id': 1,
                    'client_id': 10,
                    'full_name': 'دانشجو فعال',
                    'status': 'active',
                    'has_dossier': true,
                    'dossier_status': 'active',
                    'dossier_id': 5,
                  },
                ],
              },
            ),
          );
        },
      ),
    );
    final repo = ProfilesApiRepository(dio);
    final list = await repo.listStudentBank(
      centerId: 46,
      regionId: 34,
      q: 'فعال',
      status: 'active',
      dossierStatus: 'active',
    );
    expect(seenQuery['q'], 'فعال');
    expect(seenQuery['status'], 'active');
    expect(seenQuery['dossier_status'], 'active');
    expect(list, hasLength(1));
    expect(list.single.hasDossier, isTrue);
    expect(list.single.dossierStatus, 'active');
    expect(list.single.dossierId, 5);
  });

  test('listInvitations reads unwrapped paginated results', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'results': [
                  {
                    'id': 3,
                    'target_type': 'provider',
                    'expires_at': '2099-01-01T00:00:00Z',
                    'used_count': 0,
                    'max_uses': 1,
                  },
                ],
                'count': 1,
              },
            ),
          );
        },
      ),
    );
    final repo = ProfilesApiRepository(dio);
    final list = await repo.listInvitations(centerId: 46, regionId: 34);
    expect(list, hasLength(1));
    expect(list.single.targetType, 'provider');
  });
}
