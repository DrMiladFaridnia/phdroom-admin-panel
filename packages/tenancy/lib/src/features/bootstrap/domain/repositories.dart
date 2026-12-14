import '../../../domain/result.dart';
import 'entities.dart';

abstract class CenterBootstrapRepository {
  Future<Result<CenterBootstrapData>> bootstrapByCode(String centerCode);
}
