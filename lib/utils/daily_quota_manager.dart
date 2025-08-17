import 'package:shared_preferences/shared_preferences.dart';

class DailyQuotaManager {
  static const String _lastConversionResetTimestampKey =
      'last_conversion_reset_timestamp';
  static const String _conversionsTodayCountKey = 'conversions_today_count';
  static const int _dailyLimit = 50;

  SharedPreferences? _prefs;

  DailyQuotaManager._();

  static final DailyQuotaManager _singleton = DailyQuotaManager._();

  factory DailyQuotaManager() {
    return _singleton;
  }

  /// Initializes the SharedPreferences instance.
  /// This method must be called once, typically at app startup (e.g., in `main()` or `initState` of a top-level widget),
  /// before any other methods of this class are used.
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  DateTime getPacificMidnightUtc() {
    final nowUtc = DateTime.now().toUtc();

    final int pacificOffsetHours = 7; // Corresponds to PDT (UTC-7)

    // Get the start of the current UTC day (e.g., 2025-06-28 00:00:00.000Z)
    final startOfCurrentUtcDay =
        DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day);

    final todaysPacificMidnightUtc =
        startOfCurrentUtcDay.add(Duration(hours: pacificOffsetHours));

    // If the current UTC time is before the calculated Pacific midnight for today,
    // it means that from a Pacific Time perspective, we are still in the previous day.
    // Therefore, the relevant Pacific midnight for resetting the quota was yesterday's.
    if (nowUtc.isBefore(todaysPacificMidnightUtc)) {
      return todaysPacificMidnightUtc.subtract(const Duration(days: 1));
    } else {
      return todaysPacificMidnightUtc;
    }
  }

  DateTime getNextResetTimeUtc() {
    final nowUtc = DateTime.now().toUtc();
    final int pacificOffsetHours = 7;

    // Calculate the Pacific midnight for the current UTC day.
    final currentPacificMidnightUtcForToday =
        DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day)
            .add(Duration(hours: pacificOffsetHours));

    // If the current UTC time is before today's Pacific midnight, then today's Pacific midnight is the next reset.
    if (nowUtc.isBefore(currentPacificMidnightUtcForToday)) {
      return currentPacificMidnightUtcForToday;
    } else {
      // If today's Pacific midnight has already passed, the next reset is tomorrow's Pacific midnight.
      return currentPacificMidnightUtcForToday.add(const Duration(days: 1));
    }
  }

  int getConversionsToday() {
    if (_prefs == null) {
      throw Exception("DailyQuotaManager not initialized. Call init() first.");
    }

    final int? lastResetMillis =
        _prefs!.getInt(_lastConversionResetTimestampKey);
    final DateTime currentPacificMidnightUtc = getPacificMidnightUtc();

    // Get the current conversion count, defaulting to 0 if not found.
    int count = _prefs!.getInt(_conversionsTodayCountKey) ?? 0;

    // Check if it's the first time running (lastResetTimestampMillis is null)
    // OR if the last recorded reset point is before the current Pacific midnight.
    // If either condition is true, it signifies that a new Pacific day has started
    // since the last check or conversion.
    if (lastResetMillis == null ||
        DateTime.fromMillisecondsSinceEpoch(lastResetMillis, isUtc: true)
            .isBefore(currentPacificMidnightUtc)) {
      _prefs!.setInt(_lastConversionResetTimestampKey,
          currentPacificMidnightUtc.millisecondsSinceEpoch);
      _prefs!.setInt(_conversionsTodayCountKey, 0);
      count = 0; // Update the local count immediately to reflect the reset.
      print(
          'Quota reset for a new Pacific day (Midnight UTC: ${currentPacificMidnightUtc.toIso8601String()}).');
    }
    return count;
  }

  Future<bool> tryConsumeQuota() async {
    if (_prefs == null) {
      throw Exception("DailyQuotaManager not initialized. Call init() first.");
    }

    int currentCount = getConversionsToday();

    if (currentCount < _dailyLimit) {
      currentCount++;
      await _prefs!.setInt(_conversionsTodayCountKey, currentCount);
      print('Quota consumed. Current count: $currentCount');
      return true;
    } else {
      // Daily limit reached.
      print('Daily quota limit ($_dailyLimit) reached.');
      return false;
    }
  }

  /// Gets the remaining quota for today.
  int getRemainingQuota() {
    return _dailyLimit - getConversionsToday();
  }

  /// Gets the total daily quota limit.
  int getDailyLimit() {
    return _dailyLimit;
  }
}
