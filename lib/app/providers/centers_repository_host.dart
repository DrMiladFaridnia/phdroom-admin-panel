import 'package:centers/centers.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for the centers package.
final CentersRepository hostCentersRepository =
    CentersApiRepository(ApiClient().dio);
