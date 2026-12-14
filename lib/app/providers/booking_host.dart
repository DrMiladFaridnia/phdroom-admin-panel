import 'package:booking/booking.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostBookingDio => ApiClient().dio;

BookingRepository createHostBookingRepository() =>
    BookingApiRepository(hostBookingDio);
