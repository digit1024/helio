import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../api/repository.dart';
import '../config.dart';

import 'package:shared_preferences/shared_preferences.dart';

// Riverpod 3: StateProvider was removed; use Notifier-based providers.
class ServerBase extends Notifier<String> {
  ServerBase([this._initial]);
  final String? _initial;
  @override
  String build() => _initial ?? AppConfig.defaultServer;
  void set(String value) => state = value;
}

class AuthToken extends Notifier<String?> {
  AuthToken([this._initial]);
  final String? _initial;
  @override
  String? build() => _initial;
  void set(String? value) => state = value;
}

class AppTheme extends Notifier<ThemeMode?> {
  AppTheme([this._initial]);
  final ThemeMode? _initial;
  @override
  ThemeMode? build() => _initial;
  void set(ThemeMode? value) => state = value;
}

final serverBaseProvider = NotifierProvider<ServerBase, String>(ServerBase.new);
final tokenProvider = NotifierProvider<AuthToken, String?>(AuthToken.new);
// null => follow system
final themeModeProvider = NotifierProvider<AppTheme, ThemeMode?>(AppTheme.new);

final dioProvider = Provider<Dio>((ref) {
  return buildDio(ref.watch(serverBaseProvider), ref.watch(tokenProvider));
});

final repositoryProvider = Provider<HelioRepository>((ref) {
  return HelioRepository(ref.watch(dioProvider));
});

final isLoggedInProvider = Provider<bool>((ref) {
  final t = ref.watch(tokenProvider);
  return t != null && t.isNotEmpty;
});

// Data providers keep their previous value while refreshing (invalidate),
// so the UI doesn't flash back to a loading state and re-animate.
final statusProvider = FutureProvider.autoDispose<HelioStatus>((ref) {
  return ref.watch(repositoryProvider).status();
});
final todayProvider = FutureProvider.autoDispose<TodayOverview>((ref) {
  return ref.watch(repositoryProvider).today();
});
final scrapersProvider = FutureProvider.autoDispose<List<Scraper>>((ref) {
  return ref.watch(repositoryProvider).scrapers();
});
final summaryProvider = FutureProvider.autoDispose<Summary>((ref) {
  return ref.watch(repositoryProvider).summary();
});
final monthProvider = FutureProvider.autoDispose.family<MonthData, String>((
  ref,
  month,
) {
  return ref.watch(repositoryProvider).month(month);
});
final yearProvider = FutureProvider.autoDispose.family<YearData, int>((
  ref,
  year,
) {
  return ref.watch(repositoryProvider).year(year);
});
final dayProvider = FutureProvider.autoDispose.family<DayData, String>((
  ref,
  date,
) {
  return ref.watch(repositoryProvider).day(date);
});

class SessionStore {
  static Future<SharedPreferences> get prefs => SharedPreferences.getInstance();

  static Future<(String?, String)> load() async {
    final p = await prefs;
    return (
      p.getString(AppConfig.kToken),
      p.getString(AppConfig.kServer) ?? AppConfig.defaultServer,
    );
  }

  static Future<void> saveToken(String? token) async {
    final p = await prefs;
    if (token == null) {
      await p.remove(AppConfig.kToken);
    } else {
      await p.setString(AppConfig.kToken, token);
    }
  }

  static Future<void> saveServer(String url) async {
    final p = await prefs;
    await p.setString(AppConfig.kServer, url);
  }

  static Future<ThemeMode?> loadTheme() async {
    final p = await prefs;
    return switch (p.getString(AppConfig.kTheme)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => null,
    };
  }

  static Future<void> saveTheme(ThemeMode? mode) async {
    final p = await prefs;
    if (mode == null) {
      await p.remove(AppConfig.kTheme);
    } else {
      await p.setString(AppConfig.kTheme, mode.name);
    }
  }
}
