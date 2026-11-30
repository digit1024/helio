import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';

import '../state/providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _server;
  String? _test;

  @override
  void initState() {
    super.initState();
    _server = TextEditingController(text: ref.read(serverBaseProvider));
  }

  @override
  void dispose() {
    _server.dispose();
    super.dispose();
  }

  Future<void> _saveAndTest() async {
    final url = _server.text.trim();
    if (url.isEmpty) return;
    ref.read(serverBaseProvider.notifier).state = url;
    await SessionStore.saveServer(url);
    setState(() => _test = null);
    try {
      await ref.read(repositoryProvider).status();
      setState(() => _test = 'Connected ✓');
    } on DioException catch (e) {
      setState(
        () => _test = 'Failed: ${(e.response?.statusCode ?? e.type.name)}',
      );
    } catch (e) {
      setState(() => _test = 'Failed: $e');
    }
  }

  Future<void> _logout() async {
    await SessionStore.saveToken(null);
    if (!mounted) return;
    ref.read(tokenProvider.notifier).state = null;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(themeModeProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Settings', style: HelioText.display(size: 26)),
                const SizedBox(height: 16),
                SectionTitle('Server'),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _server,
                        style: HelioText.ui(size: 15),
                        decoration: const InputDecoration(
                          labelText: 'Base URL',
                          hintText: 'http://helio.local:8081',
                        ),
                      ),
                      if (_test != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _test!,
                            style: HelioText.ui(
                              size: 13,
                              color: _test!.contains('✓')
                                  ? HelioColors.positive
                                  : HelioColors.danger,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: _saveAndTest,
                              child: const Text('Save & test'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SectionTitle('Appearance'),
                AppCard(
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                      ),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                    ],
                    selected: {mode ?? ThemeMode.system},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) {
                      final m = s.first;
                      ref.read(themeModeProvider.notifier).state = m;
                      SessionStore.saveTheme(m);
                    },
                  ),
                ),
                const SizedBox(height: 18),
                SectionTitle('Account'),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.verified_user,
                          color: HelioColors.textSecondary,
                        ),
                        title: Text('Signed in', style: HelioText.ui(size: 15)),
                        trailing: Icon(
                          Icons.check_circle,
                          color: HelioColors.positive,
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(Icons.logout, color: HelioColors.danger),
                        title: Text(
                          'Log out',
                          style: HelioText.ui(
                            size: 15,
                            color: HelioColors.danger,
                          ),
                        ),
                        onTap: _logout,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SectionTitle('About'),
                AppCard(
                  child: Row(
                    children: [
                      const Logo(size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Helio',
                              style: HelioText.ui(
                                size: 16,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Zeversolar Evershine TLC8000 monitor',
                              style: HelioText.ui(
                                size: 12,
                                color: HelioColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'v1.0',
                        style: HelioText.ui(
                          size: 12,
                          color: HelioColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
