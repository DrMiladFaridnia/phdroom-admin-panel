import 'package:accounting/accounting.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostAccountingDio => ApiClient().dio;

AccountingRepository createHostAccountingRepository() =>
    AccountingApiRepository(hostAccountingDio);
