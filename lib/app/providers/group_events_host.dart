import 'package:dio/dio.dart';
import 'package:group_events/group_events.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostGroupEventsDio => ApiClient().dio;

GroupEventsRepository createHostGroupEventsRepository() =>
    GroupEventsApiRepository(hostGroupEventsDio);
