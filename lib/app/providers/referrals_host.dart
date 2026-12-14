import 'package:dio/dio.dart';
import 'package:referrals/referrals.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

Dio get hostReferralsDio => ApiClient().dio;

ReferralsRepository createHostReferralsRepository() =>
    ReferralsApiRepository(hostReferralsDio);
