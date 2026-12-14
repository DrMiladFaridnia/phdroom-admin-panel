import 'package:consent/consent.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for the consent package.
final ConsentRepository hostConsentRepository =
    ConsentApiRepository(ApiClient().dio);
