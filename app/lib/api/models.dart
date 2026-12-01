class Impact {
  final double co2Kg;
  final double kmEv;
  final double treesPerYear;
  Impact(this.co2Kg, this.kmEv, this.treesPerYear);
  factory Impact.fromJson(Map<String, dynamic> j) => Impact(
    (j['co2_kg'] as num?)?.toDouble() ?? 0,
    (j['km_ev'] as num?)?.toDouble() ?? 0,
    (j['trees_per_year'] as num?)?.toDouble() ?? 0,
  );
}

class HelioStatus {
  final String serverTime;
  final String version;
  final bool inverterOnline;
  final String? lastReadingAt;
  final int? secondsSinceLast;
  final bool stale;
  final int capacityW;
  final String? loggerId;
  final String? sn;
  final int samplesToday;
  final String date;
  final bool scraperOnline;
  final int? secondsSinceHeartbeat;
  final String state; // Live | Night | Degraded | Offline
  HelioStatus.fromJson(Map<String, dynamic> j)
    : serverTime = j['server_time'] ?? '',
      version = j['version'] ?? '',
      inverterOnline = j['inverter_online'] == true,
      lastReadingAt = j['last_reading_at'],
      secondsSinceLast = (j['seconds_since_last'] as num?)?.toInt(),
      stale = j['stale'] == true,
      capacityW = (j['capacity_w'] as num?)?.toInt() ?? 8000,
      loggerId = j['logger_id'],
      sn = j['sn'],
      samplesToday = (j['samples_today'] as num?)?.toInt() ?? 0,
      date = j['date'] ?? '',
      scraperOnline = j['scraper_online'] == true,
      secondsSinceHeartbeat = (j['seconds_since_heartbeat'] as num?)?.toInt(),
      state = j['state'] ?? (j['inverter_online'] == true ? 'Live' : 'Offline');
}

class Scraper {
  final String id;
  final String? label;
  final String? sn;
  final String? lastSeenAt;
  final bool online;
  final int? secondsSinceHeartbeat;
  final bool inverterOnline;
  final int? watts;
  final int? rssi;
  final int? freeHeap;
  final int? uptimeS;
  final int? restarts;
  final String? reason;
  final String? cause;
  Scraper.fromJson(Map<String, dynamic> j)
    : id = j['scraper_id'] ?? '',
      label = j['label'],
      sn = j['sn'],
      lastSeenAt = j['last_seen_at'],
      online = j['online'] == true,
      secondsSinceHeartbeat = (j['seconds_since_heartbeat'] as num?)?.toInt(),
      inverterOnline = j['inverter_online'] == true,
      watts = (j['last_watts'] as num?)?.toInt(),
      rssi = (j['rssi'] as num?)?.toInt(),
      freeHeap = (j['free_heap'] as num?)?.toInt(),
      uptimeS = (j['uptime_s'] as num?)?.toInt(),
      restarts = (j['restarts'] as num?)?.toInt(),
      reason = j['reason'],
      cause = j['cause'];

  String get uptime {
    final s = uptimeS ?? 0;
    final h = s ~/ 3600, m = (s % 3600) ~/ 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m ${s % 60}s';
  }
}

class TodayOverview {
  final String date;
  final int powerW;
  final int capacityW;
  final bool online;
  final String? updatedAt;
  final double energyTodayKwh;
  final int peakPowerW;
  final String? peakAt;
  final int uptimePct;
  final List<int> hourly;
  final double yesterdayKwh;
  final Impact impact;
  TodayOverview.fromJson(Map<String, dynamic> j)
    : date = j['date'] ?? '',
      powerW = (j['power_w'] as num?)?.toInt() ?? 0,
      capacityW = (j['capacity_w'] as num?)?.toInt() ?? 8000,
      online = j['online'] == true,
      updatedAt = j['updated_at'],
      energyTodayKwh = (j['energy_today_kwh'] as num?)?.toDouble() ?? 0,
      peakPowerW = (j['peak_power_w'] as num?)?.toInt() ?? 0,
      peakAt = j['peak_at'],
      uptimePct = (j['uptime_pct'] as num?)?.toInt() ?? 0,
      hourly = _hourly(j['hourly']),
      yesterdayKwh = (j['yesterday_kwh'] as num?)?.toDouble() ?? 0,
      impact = Impact.fromJson(j['impact'] ?? {});

  double get capacityPct =>
      capacityW == 0 ? 0 : (powerW / capacityW).clamp(0.0, 1.0);
}

class SeriesPoint {
  final String t;
  final int powerW;
  SeriesPoint(this.t, this.powerW);
  factory SeriesPoint.fromJson(Map<String, dynamic> j) => SeriesPoint(
    j['t']?.toString() ?? '',
    (j['power_w'] as num?)?.toInt() ?? 0,
  );
}

class DayData {
  final String date;
  final double energyKwh;
  final int peakPowerW;
  final double onlineFraction;
  final List<SeriesPoint> series;
  final List<int> hourly;
  DayData.fromJson(Map<String, dynamic> j)
    : date = j['date'] ?? '',
      energyKwh = (j['energy_kwh'] as num?)?.toDouble() ?? 0,
      peakPowerW = (j['peak_power_w'] as num?)?.toInt() ?? 0,
      onlineFraction = (j['online_fraction'] as num?)?.toDouble() ?? 0,
      series = ((j['series'] as List?) ?? [])
          .map((e) => SeriesPoint.fromJson(e))
          .toList(),
      hourly = _hourly(j['hourly']);
}

class MonthDay {
  final String date;
  final double energyKwh;
  final int peakPowerW;
  final double online;
  MonthDay.fromJson(Map<String, dynamic> j)
    : date = j['date'] ?? '',
      energyKwh = (j['energy_kwh'] as num?)?.toDouble() ?? 0,
      peakPowerW = (j['peak_power_w'] as num?)?.toInt() ?? 0,
      online = (j['online'] as num?)?.toDouble() ?? 0;
}

class MonthData {
  final String month;
  final double energyKwh;
  final double avgDailyKwh;
  final String? bestDate;
  final double bestKwh;
  final double prevMonthKwh;
  final List<MonthDay> days;
  MonthData.fromJson(Map<String, dynamic> j)
    : month = j['month'] ?? '',
      energyKwh = (j['energy_kwh'] as num?)?.toDouble() ?? 0,
      avgDailyKwh = (j['avg_daily_kwh'] as num?)?.toDouble() ?? 0,
      bestDate = j['best_day']?['date'],
      bestKwh = (j['best_day']?['energy_kwh'] as num?)?.toDouble() ?? 0,
      prevMonthKwh = (j['prev_month_kwh'] as num?)?.toDouble() ?? 0,
      days = ((j['days'] as List?) ?? [])
          .map((e) => MonthDay.fromJson(e))
          .toList();
}

class YearMonth {
  final String month;
  final double energyKwh;
  final int peakPowerW;
  YearMonth.fromJson(Map<String, dynamic> j)
    : month = j['month'] ?? '',
      energyKwh = (j['energy_kwh'] as num?)?.toDouble() ?? 0,
      peakPowerW = (j['peak_power_w'] as num?)?.toInt() ?? 0;
}

class YearData {
  final int year;
  final double energyKwh;
  final double prevYearKwh;
  final String? bestMonth;
  final List<YearMonth> months;
  YearData.fromJson(Map<String, dynamic> j)
    : year = (j['year'] as num?)?.toInt() ?? 0,
      energyKwh = (j['energy_kwh'] as num?)?.toDouble() ?? 0,
      prevYearKwh = (j['prev_year_kwh'] as num?)?.toDouble() ?? 0,
      bestMonth = j['best_month']?['month'],
      months = ((j['months'] as List?) ?? [])
          .map((e) => YearMonth.fromJson(e))
          .toList();
}

class Summary {
  final String? firstReading;
  final String? lastReading;
  final double lifetimeKwh;
  final int totalDays;
  final double avgDailyKwh;
  final String? bestDate;
  final double bestKwh;
  final int currentStreak;
  final int longestStreak;
  final Impact impact;
  final List<YearEnergy> byYear;
  Summary.fromJson(Map<String, dynamic> j)
    : firstReading = j['first_reading'],
      lastReading = j['last_reading'],
      lifetimeKwh = (j['lifetime_kwh'] as num?)?.toDouble() ?? 0,
      totalDays = (j['total_days'] as num?)?.toInt() ?? 0,
      avgDailyKwh = (j['avg_daily_kwh'] as num?)?.toDouble() ?? 0,
      bestDate = j['best_day']?['date'],
      bestKwh = (j['best_day']?['energy_kwh'] as num?)?.toDouble() ?? 0,
      currentStreak = (j['current_streak_days'] as num?)?.toInt() ?? 0,
      longestStreak = (j['longest_streak_days'] as num?)?.toInt() ?? 0,
      impact = Impact.fromJson(j['impact'] ?? {}),
      byYear = ((j['by_year'] as List?) ?? [])
          .map((e) => YearEnergy.fromJson(e))
          .toList();
}

class YearEnergy {
  final int year;
  final double energyKwh;
  YearEnergy.fromJson(Map<String, dynamic> j)
    : year = (j['year'] as num?)?.toInt() ?? 0,
      energyKwh = (j['energy_kwh'] as num?)?.toDouble() ?? 0;
}

List<int> _hourly(dynamic raw) {
  final out = List<int>.filled(24, 0);
  if (raw is List) {
    for (final e in raw) {
      if (e is Map) {
        final h = (e['h'] as num?)?.toInt();
        final p = (e['power_w'] as num?)?.toInt() ?? 0;
        if (h != null && h >= 0 && h < 24) out[h] = p;
      }
    }
  }
  return out;
}
