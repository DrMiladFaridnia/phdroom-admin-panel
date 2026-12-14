import 'package:dio/dio.dart';
import 'package:organizations/organizations.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostOrganizationsDio => ApiClient().dio;

OrganizationsRepository createHostOrganizationsRepository() =>
    OrganizationsApiRepository(hostOrganizationsDio);
