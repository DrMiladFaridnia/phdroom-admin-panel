import 'package:scheduling/scheduling.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for the scheduling package.
SchedulingRepository createHostSchedulingRepository() =>
    SchedulingApiRepository(ApiClient().dio);
