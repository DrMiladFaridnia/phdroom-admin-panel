import 'package:profiles/profiles.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for the profiles package.
final ProfilesRepository hostProfilesRepository =
    ProfilesApiRepository(ApiClient().dio);
