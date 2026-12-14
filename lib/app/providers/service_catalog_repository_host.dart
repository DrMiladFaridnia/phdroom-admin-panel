import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for the service_catalog package.
final ServiceCatalogRepository hostServiceCatalogRepository =
    ServiceCatalogApiRepository(ApiClient().dio);
