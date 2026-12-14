import 'package:dio/dio.dart';
import 'package:secure_messaging/secure_messaging.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostSecureMessagingDio => ApiClient().dio;

SecureMessagingRepository createHostSecureMessagingRepository() =>
    SecureMessagingApiRepository(hostSecureMessagingDio);
