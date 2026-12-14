import "package:flutter_riverpod/flutter_riverpod.dart";

import "../domain/repositories.dart";

final receptionRepositoryProvider = Provider<ReceptionRepository>((ref) {
  throw UnimplementedError("Override receptionRepositoryProvider with Dio client");
});
