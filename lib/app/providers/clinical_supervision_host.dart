import 'package:clinical_supervision/clinical_supervision.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostClinicalSupervisionDio => ApiClient().dio;

ClinicalSupervisionRepository createHostClinicalSupervisionRepository() =>
    ClinicalSupervisionApiRepository(hostClinicalSupervisionDio);
