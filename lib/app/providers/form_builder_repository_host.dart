import 'package:form_builder/form_builder.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for the form_builder package.
final FormBuilderRepository hostFormBuilderRepository =
    FormBuilderApiRepository(ApiClient().dio);
