import 'package:resources/resources.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for the resources package.
final ResourcesRepository hostResourcesRepository =
    ResourcesApiRepository(ApiClient().dio);
