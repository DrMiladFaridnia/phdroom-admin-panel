import 'package:centers/centers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCentersRepo implements CentersRepository {
  @override
  Future<CenterMyContextData> getMyContext(int centerId) async {
    return CenterMyContextData.fromJson({
      'account_mode': 'staff',
      'is_customer': false,
      'is_counselor': false,
      'is_staff': true,
      'roles': const [],
      'default_branch_id': 1,
      'center_id': centerId,
      'region_id': 1,
      'profile_complete': true,
    });
  }

  @override
  Future<CenterProfileData> getMe({
    required int centerId,
    required int regionId,
  }) async {
    return CenterProfileData.fromJson({
      'id': 1,
      'cloud_center_id': centerId,
      'cloud_center_name': 'تست',
      'license_number': 'L-1',
      'technical_lead_name': '',
      'public_address': 'تهران',
      'public_phone': '',
      'public_email': '',
      'primary_color': '#112233',
      'secondary_color': '',
      'logo': '',
      'custom_domain': '',
      'center_code': 'demo',
      'is_public': true,
      'accepted_methods': ['wallet'],
      'working_hours': {},
      'capacity': 10,
    });
  }

  @override
  Future<CenterProfileData> patchMe(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) =>
      getMe(centerId: centerId, regionId: regionId);

  @override
  Future<List<BranchData>> listBranches({
    required int centerId,
    required int regionId,
  }) async =>
      [
        BranchData.fromJson({
          'id': 1,
          'name': 'شعبه ۱',
          'address': 'الف',
          'is_active': true,
          'sort_order': 0,
        }),
      ];

  @override
  Future<BranchData> createBranch(
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      BranchData.fromJson({...body, 'id': 2, 'is_active': true, 'sort_order': 0});

  @override
  Future<BranchData> patchBranch(
    int id,
    Map<String, dynamic> body, {
    required int centerId,
    required int regionId,
  }) async =>
      BranchData.fromJson({'id': id, 'name': 'x', 'address': '', 'is_active': true, 'sort_order': 0});

  @override
  Future<List<CenterModuleRow>> listModules({
    required int centerId,
    required int regionId,
  }) async =>
      [
        CenterModuleRow.fromJson({
          'module_name': 'centers',
          'is_active': true,
          'is_available': true,
          'is_core': false,
        }),
      ];

  @override
  Future<List<CenterModuleRow>> putModules(
    List<CenterModuleRow> rows, {
    required int centerId,
    required int regionId,
  }) async =>
      rows;

  @override
  Future<List<CenterRoleMappingRow>> listRoleMappings({
    required int centerId,
    required int regionId,
  }) async =>
      const [];

  @override
  Future<List<CenterRoleMappingRow>> putRoleMappings(
    List<CenterRoleMappingRow> rows, {
    required int centerId,
    required int regionId,
  }) async =>
      rows;
}

void main() {
  test('fake repository returns profile and branch', () async {
    final repo = _FakeCentersRepo();
    final me = await repo.getMe(centerId: 5, regionId: 1);
    expect(me.cloudCenterId, 5);
    expect(me.primaryColor, '#112233');
    final branches = await repo.listBranches(centerId: 5, regionId: 1);
    expect(branches.single.name, 'شعبه ۱');
  });

  test('module row toJson keeps flags', () {
    const row = CenterModuleRow(
      moduleName: 'profiles',
      isActive: true,
      isAvailable: false,
      isCore: false,
    );
    expect(row.toJson()['is_available'], false);
  });

  test('listBranches reads ResponseInterceptor-unwrapped list', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Mimic host ResponseInterceptor: envelope already unwrapped to List.
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: [
                {
                  'id': 1,
                  'name': 'شعبه مدرس',
                  'address': 'بلوار مدرس',
                  'is_active': true,
                  'sort_order': 0,
                },
              ],
            ),
          );
        },
      ),
    );
    final repo = CentersApiRepository(dio);
    final branches = await repo.listBranches(centerId: 46, regionId: 34);
    expect(branches, hasLength(1));
    expect(branches.single.name, 'شعبه مدرس');
  });

  test('listBranches reads raw success envelope', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'success': true,
                'data': [
                  {
                    'id': 2,
                    'name': 'شعبه ۲',
                    'address': '',
                    'is_active': true,
                    'sort_order': 0,
                  },
                ],
              },
            ),
          );
        },
      ),
    );
    final repo = CentersApiRepository(dio);
    final branches = await repo.listBranches(centerId: 46, regionId: 34);
    expect(branches.single.name, 'شعبه ۲');
  });
}
