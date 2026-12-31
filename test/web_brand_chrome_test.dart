import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/web_brand_chrome.dart';

void main() {
  group('resolveBrowserTabTitle', () {
    test('uses the dedicated PhDRoom title on the admin host', () {
      expect(
        resolveBrowserTabTitle(host: 'admin.phdroom.ir', brandName: 'جانا'),
        'PhDRoom',
      );
    });

    test('normalizes the admin host and keeps title exact', () {
      expect(
        resolveBrowserTabTitle(host: 'ADMIN.PHDROOM.IR.', brandName: 'Jana'),
        'PhDRoom',
      );
    });

    test('preserves tenant branding on other hosts', () {
      expect(
        resolveBrowserTabTitle(host: 'jana.center', brandName: 'جانا'),
        'جانا',
      );
    });

    test('does not treat other PhDRoom subdomains as the admin host', () {
      expect(
        resolveBrowserTabTitle(
          host: 'portal.phdroom.ir',
          brandName: 'پورتال PhDRoom',
        ),
        'پورتال PhDRoom',
      );
    });

    test(
      'preserves the default app title when branding is empty elsewhere',
      () {
        expect(
          resolveBrowserTabTitle(host: 'jana.center', brandName: ' '),
          'PhdRoom',
        );
      },
    );
  });
}
