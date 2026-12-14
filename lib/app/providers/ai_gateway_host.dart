import 'package:ai_gateway/ai_gateway.dart';
import 'package:dio/dio.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostAiGatewayDio => ApiClient().dio;

AiGatewayRepository createHostAiGatewayRepository() =>
    AiGatewayApiRepository(hostAiGatewayDio);

AiGatewayFeaturesRepository createHostAiGatewayFeaturesRepository() =>
    AiGatewayFeaturesApiRepository(hostAiGatewayDio);
