import 'package:documents/documents.dart';

import 'package:smart_admin_app/shared/_host/app/services/api_client.dart';

/// Host bridge: Dio-backed repository for the documents package.
final DocumentsRepository hostDocumentsRepository =
    DocumentsApiRepository(ApiClient().dio);
