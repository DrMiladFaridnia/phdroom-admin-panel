import 'package:dio/dio.dart';
import 'package:online_meetings/online_meetings.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostOnlineMeetingsDio => ApiClient().dio;

OnlineMeetingsRepository createHostOnlineMeetingsRepository() =>
    OnlineMeetingsApiRepository(hostOnlineMeetingsDio);
