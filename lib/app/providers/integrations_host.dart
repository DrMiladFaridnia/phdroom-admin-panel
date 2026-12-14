import 'package:dio/dio.dart';
import 'package:integrations/integrations.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostIntegrationsDio => ApiClient().dio;

IntegrationsRepository createHostIntegrationsRepository() =>
    IntegrationsApiRepository(hostIntegrationsDio);
