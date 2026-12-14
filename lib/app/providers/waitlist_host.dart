import 'package:dio/dio.dart';
import 'package:waitlist/waitlist.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostWaitlistDio => ApiClient().dio;

WaitlistRepository createHostWaitlistRepository() =>
    WaitlistApiRepository(hostWaitlistDio);
