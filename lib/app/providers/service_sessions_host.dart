import 'package:dio/dio.dart';
import 'package:service_sessions/service_sessions.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostServiceSessionsDio => ApiClient().dio;

ServiceSessionsRepository createHostServiceSessionsRepository() =>
    ServiceSessionsApiRepository(hostServiceSessionsDio);
