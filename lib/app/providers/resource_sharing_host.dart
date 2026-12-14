import 'package:dio/dio.dart';
import 'package:resource_sharing/resource_sharing.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostResourceSharingDio => ApiClient().dio;

ResourceSharingRepository createHostResourceSharingRepository() =>
    ResourceSharingApiRepository(hostResourceSharingDio);
