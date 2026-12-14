import 'package:screening/screening.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for the screening package.
final ScreeningRepository hostScreeningRepository =
    ScreeningApiRepository(ApiClient().dio);
