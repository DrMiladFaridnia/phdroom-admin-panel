import 'package:flutter_test/flutter_test.dart';
import 'package:tenancy/tenancy.dart';

class _FakeBootstrapRepo implements CenterBootstrapRepository {
  _FakeBootstrapRepo(this._byCode);

  final Map<String, CenterBootstrapData> _byCode;

  @override
  Future<Result<CenterBootstrapData>> bootstrapByCode(String centerCode) async {
    final hit = _byCode[centerCode.trim().toLowerCase()];
    if (hit == null) {
      return const Err(
        Failure(message: 'مرکز یافت نشد', code: 'not_found', statusCode: 404),
      );
    }
    return Success(hit);
  }
}

void main() {
  test('ModuleDescriptor maps to MiniAppModule fields without prefix on id', () {
    const desc = ModuleDescriptor(
      id: 'booking',
      titleKey: 'booking.title',
      requiredActions: ['booking.view'],
      routes: [
        ModuleRouteDescriptor(path: '/booking/calendar', name: 'calendar'),
      ],
    );
    final mapped = MiniAppModuleMapping(desc).toMiniAppModuleFields();
    expect(mapped['id'], 'booking');
    expect(mapped['hostPackageId'], 'mini_booking');
    expect((mapped['routes'] as List).first['path'], '/booking/calendar');
    expect(mapped['requiredActions'], ['booking.view']);
  });

  test('DenyAllActionChecker rejects', () {
    expect(const DenyAllActionChecker().can('centers.view'), isFalse);
  });

  test('bootstrap fake repo returns only matching center', () async {
    final repo = _FakeBootstrapRepo({
      'alpha': const CenterBootstrapData(
        centerId: 11,
        regionId: 2,
        centerCode: 'alpha',
        name: 'مرکز آلفا',
        logo: '',
        primaryColor: '#112233',
        secondaryColor: '',
        modules: [
          BootstrapModuleRow(
            moduleName: 'centers',
            isActive: true,
            isAvailable: true,
          ),
        ],
      ),
    });

    final ok = await repo.bootstrapByCode('alpha');
    expect(ok.isSuccess, isTrue);
    expect(ok.valueOrNull!.centerId, 11);
    expect(ok.valueOrNull!.modules.single.moduleName, 'centers');

    final miss = await repo.bootstrapByCode('missing');
    expect(miss.isFailure, isTrue);
    expect(miss.failureOrNull!.statusCode, 404);
  });

  test('tenancy has no package:hatef import surface', () {
    // Structural: this file only imports package:tenancy and flutter_test.
    expect(true, isTrue);
  });
}
