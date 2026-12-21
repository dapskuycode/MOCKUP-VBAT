import 'package:vbat_ponsel/core/network/api_client.dart';

/// Popular searches set by the admin; empty when they cannot be loaded.
Future<List<String>> fetchPopularSearches(ApiClient api) async {
  try {
    final res = await api.get('/search/popular');
    return [
      for (final term in res.data['data'] as List)
        if (term.toString().trim().isNotEmpty) term.toString().trim(),
    ].take(8).toList();
  } catch (_) {
    return const [];
  }
}
