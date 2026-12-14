import 'package:dio/dio.dart';
import 'package:service_catalog/service_catalog.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostServiceCatalogDio => ApiClient().dio;

ServiceCatalogRepository createHostServiceCatalogRepository() =>
    ServiceCatalogApiRepository(hostServiceCatalogDio);
