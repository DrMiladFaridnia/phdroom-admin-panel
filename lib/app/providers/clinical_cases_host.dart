import 'package:clinical_cases/clinical_cases.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostClinicalCasesDio => ApiClient().dio;

ClinicalCasesRepository createHostClinicalCasesRepository() =>
    ClinicalCasesApiRepository(hostClinicalCasesDio);

ClinicalNotesRepository createHostClinicalNotesRepository() =>
    ClinicalNotesApiRepository(hostClinicalCasesDio);
