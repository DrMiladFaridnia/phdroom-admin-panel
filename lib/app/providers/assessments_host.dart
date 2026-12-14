import 'package:assessments/assessments.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostAssessmentsDio => ApiClient().dio;

AssessmentsRepository createHostAssessmentsRepository() =>
    AssessmentsApiRepository(hostAssessmentsDio);
