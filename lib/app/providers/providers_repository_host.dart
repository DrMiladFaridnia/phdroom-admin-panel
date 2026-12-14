import 'package:providers/providers.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for provider services / licenses.
final ProviderServicesRepository hostProviderServicesRepository =
    ProviderServicesApiRepository(ApiClient().dio);
