import 'package:client_subscriptions/client_subscriptions.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostClientSubscriptionsDio => ApiClient().dio;

ClientSubscriptionsRepository createHostClientSubscriptionsRepository() =>
    ClientSubscriptionsApiRepository(hostClientSubscriptionsDio);
