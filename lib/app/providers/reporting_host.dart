import 'package:dio/dio.dart';
import 'package:reporting/reporting.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostReportingDio => ApiClient().dio;

ReportingRepository createHostReportingRepository() =>
    ReportingApiRepository(hostReportingDio);
