import 'package:dio/dio.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';

/// A null field means the server did not answer that part.
class GamificationSnapshot {
  final int? streakDays;
  final Set<String>? unlockedBadgeCodes;
  final List<Map<String, dynamic>>? badges;

  const GamificationSnapshot({
    required this.streakDays,
    required this.unlockedBadgeCodes,
    this.badges,
  });
}

class GamificationRepository {
  final ApiClient api;

  GamificationRepository({ApiClient? api}) : api = api ?? ApiClient(dio: Dio());

  /// Reads `{current_streak, last_activity_date, active_today}` and the older
  /// list of streaks, which never fell back to 0 after a missed day.
  static int? readStreak(Object? data, {DateTime? now}) {
    if (data is List) {
      final rows = data.whereType<Map>().toList();
      if (rows.isEmpty) return 0;
      data = rows.firstWhere(
        (r) => r['type'] == 'learning',
        orElse: () => rows.first,
      );
    }
    if (data is! Map) return null;
    final days = (data['current_streak'] as num?)?.toInt() ?? 0;
    final last = DateTime.tryParse(data['last_activity_date']?.toString() ?? '');
    if (last == null) return days;
    final jakarta = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 7));
    final yesterday = DateTime.utc(jakarta.year, jakarta.month, jakarta.day - 1);
    return DateTime.utc(last.year, last.month, last.day).isBefore(yesterday)
        ? 0
        : days;
  }

  Future<Object?> _data(String path) async {
    try {
      final res = await api.get(path);
      final body = res.data;
      return body is Map && body['success'] != false ? body['data'] : null;
    } catch (_) {
      return null;
    }
  }

  Future<GamificationSnapshot> fetchUserGamification() async {
    final results = await Future.wait([
      _data('/streaks'),
      _data('/achievements'),
      _data('/badges'),
    ]);

    Set<String>? unlocked;
    if (results[1] is List) {
      unlocked = {
        for (final item in (results[1] as List).whereType<Map>())
          ?(item['code']?.toString() ??
              (item['badge'] is Map
                  ? (item['badge'] as Map)['code']?.toString()
                  : null)),
      }..remove('');
    }

    List<Map<String, dynamic>>? badges;
    if (results[2] is List) {
      badges = [
        for (final b in (results[2] as List).whereType<Map>())
          if (b['code'] is String && b['name'] is String)
            Map<String, dynamic>.from(b),
      ];
    }

    return GamificationSnapshot(
      streakDays: readStreak(results[0]),
      unlockedBadgeCodes: unlocked,
      badges: badges,
    );
  }
}
