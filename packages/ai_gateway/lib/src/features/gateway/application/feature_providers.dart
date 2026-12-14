import "package:flutter_riverpod/flutter_riverpod.dart";

import "../domain/feature_repositories.dart";

final aiGatewayFeaturesRepositoryProvider =
    Provider<AiGatewayFeaturesRepository>((ref) {
  throw UnimplementedError(
    "Override aiGatewayFeaturesRepositoryProvider with Dio client",
  );
});
