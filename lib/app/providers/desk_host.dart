import 'package:center_desk/center_desk.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostDeskDio => ApiClient().dio;

DeskRepository createHostDeskRepository() => DeskApiRepository(hostDeskDio);

ReceptionRepository createHostReceptionRepository() =>
    ReceptionApiRepository(hostDeskDio);
