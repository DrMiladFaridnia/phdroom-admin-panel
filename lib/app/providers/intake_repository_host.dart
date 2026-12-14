import 'package:intake/intake.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for the intake package.
final IntakeRepository hostIntakeRepository =
    IntakeApiRepository(ApiClient().dio);
