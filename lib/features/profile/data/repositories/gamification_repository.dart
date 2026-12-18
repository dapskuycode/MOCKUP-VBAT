import 'package:dio/dio.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';

class GamificationSnapshot {
  final int streakDays;
  final Set<String> unlockedBadgeCodes;

  const GamificationSnapshot({
    required this.streakDays,
    required this.unlockedBadgeCodes,
  });
}

class GamificationRepository {
  final ApiClient api;

  GamificationRepository({ApiClient? api}) : api = api ?? ApiClient(dio: Dio());

  Future<GamificationSnapshot> fetchUserGamification() async {
    int streakDays = 0;
    final Set<String> unlocked = {};

    try {
      final streakRes = await api.get('/streaks');
      final body = streakRes.data is Map ? streakRes.data as Map : const {};
      final data = body['data'];
      if (data is Map) {
        streakDays =
            (data['current_streak'] as num?)?.toInt() ??
            (data['streak_days'] as num?)?.toInt() ??
            0;
      }
    } catch (_) {}

    try {
      final achRes = await api.get('/achievements');
      final body = achRes.data is Map ? achRes.data as Map : const {};
      final data = body['data'];
      if (data is List) {
        for (final item in data.whereType<Map>()) {
          final code =
              item['code']?.toString() ??
              (item['badge'] is Map
                  ? (item['badge'] as Map)['code']?.toString()
                  : null);
          if (code != null && code.isNotEmpty) {
            unlocked.add(code);
          }
        }
      }
    } catch (_) {}

    return GamificationSnapshot(
      streakDays: streakDays,
      unlockedBadgeCodes: unlocked,
    );
  }
}
