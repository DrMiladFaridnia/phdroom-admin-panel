/// GHX-FIX1 · shared list/map parse for Dio after [ResponseInterceptor] unwrap.
///
/// Accepts:
/// - bare `List`
/// - `{results: [...]}` / `{items: [...]}`
/// - still-wrapped `{data: List|Map}` / `{data: {results|items}}`
library;

List<Map<String, dynamic>> apiListPayload(dynamic body) {
  List? list;
  if (body is List) {
    list = body;
  } else if (body is Map) {
    final data = body['data'];
    if (data is List) {
      list = data;
    } else if (data is Map) {
      final nested = data['results'] ?? data['items'];
      if (nested is List) list = nested;
    }
    list ??= body['results'] is List
        ? body['results'] as List
        : (body['items'] is List ? body['items'] as List : null);
  }
  if (list == null) return const [];
  return list
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}

Map<String, dynamic> apiMapPayload(dynamic body) {
  if (body is Map) {
    final data = body['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    // Already unwrapped object payload
    if (body.containsKey('success') && body['data'] == null) {
      return <String, dynamic>{};
    }
    return Map<String, dynamic>.from(body);
  }
  return <String, dynamic>{};
}
