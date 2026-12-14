import 'package:care_plans/care_plans.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostCarePlansDio => ApiClient().dio;

CarePlansRepository createHostCarePlansRepository() =>
    CarePlansApiRepository(hostCarePlansDio);
