import 'package:dio/dio.dart';
import 'package:support_center/support_center.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostSupportCenterDio => ApiClient().dio;

SupportCenterRepository createHostSupportCenterRepository() =>
    SupportCenterApiRepository(hostSupportCenterDio);
