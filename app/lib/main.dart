import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'config.dart';
import 'features/day_detail_screen.dart';
import 'features/history_screen.dart';
import 'features/insights_screen.dart';
import 'features/login_screen.dart';
import 'features/settings_screen.dart';
import 'features/today_screen.dart';
import 'shell.dart';
import 'state/providers.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (token, base) = await SessionStore.load();
  final theme = await SessionStore.loadTheme();
  runApp(
    ProviderScope(
      overrides: [
        tokenProvider.overrideWith(() => AuthToken(token)),
        serverBaseProvider.overrideWith(() => ServerBase(base)),
        themeModeProvider.overrideWith(() => AppTheme(theme)),
      ],
      child: const HelioApp(),
    ),
  );
}

class HelioApp extends ConsumerStatefulWidget {
  const HelioApp({super.key});
  @override
  ConsumerState<HelioApp> createState() => _HelioAppState();
}

class _HelioAppState extends ConsumerState<HelioApp> {
  final _refresh = ValueNotifier<int>(0);
  late final GoRouter _router = _buildRouter();

  @override
  void dispose() {
    _refresh.dispose();
    super.dispose();
  }

  GoRouter _buildRouter() {
    return GoRouter(
      initialLocation: '/today',
      refreshListenable: _refresh,
      redirect: (context, state) {
        final logged = ref.read(isLoggedInProvider);
        final isLogin = state.matchedLocation == '/login';
        if (!logged && !isLogin) return '/login';
        if (logged && isLogin) return '/today';
        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
        GoRoute(
          path: '/day-detail',
          builder: (_, state) => DayDetailScreen(
            date:
                state.uri.queryParameters['date'] ??
                DateTime.now().toIso8601String().substring(0, 10),
          ),
        ),
        ShellRoute(
          builder: (_, state, child) =>
              AppShell(location: state.uri.path, child: child),
          routes: [
            GoRoute(path: '/today', builder: (_, __) => const TodayScreen()),
            GoRoute(
              path: '/insights',
              builder: (_, __) => const InsightsScreen(),
            ),
            GoRoute(
              path: '/history',
              builder: (_, __) => const HistoryScreen(),
            ),
            GoRoute(
              path: '/settings',
              builder: (_, __) => const SettingsScreen(),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(isLoggedInProvider, (_, __) => _refresh.value++);
    final mode = ref.watch(themeModeProvider) ?? ThemeMode.system;
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      themeMode: mode,
      theme: helioTheme(brightness: Brightness.light),
      darkTheme: helioTheme(brightness: Brightness.dark),
      routerConfig: _router,
    );
  }
}
