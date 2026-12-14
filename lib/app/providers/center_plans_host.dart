import 'package:center_plans/center_plans.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostCenterPlansDio => ApiClient().dio;

CenterPlansRepository createHostCenterPlansRepository() =>
    CenterPlansApiRepository(hostCenterPlansDio);
