import 'package:audit_trail/audit_trail.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostAuditTrailDio => ApiClient().dio;

AuditTrailRepository createHostAuditTrailRepository() =>
    AuditTrailApiRepository(hostAuditTrailDio);
