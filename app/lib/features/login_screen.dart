import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/api_client.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/logo.dart';

import 'package:dio/dio.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _user = TextEditingController(text: 'admin');
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(repositoryProvider);
      final token = await repo.login(_user.text.trim(), _pass.text);
      await SessionStore.saveToken(token);
      if (!mounted) return;
      ref.read(tokenProvider.notifier).state = token;
      context.go('/today');
    } on DioException catch (e) {
      setState(
        () => _error = e.response?.statusCode == 401
            ? 'Invalid username or password'
            : describeError(e),
      );
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = ref.watch(serverBaseProvider);
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -120,
            right: -120,
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    HelioColors.accent.withValues(alpha: 0.35),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Column(
                  children: [
                    const Logo(size: 56),
                    const SizedBox(height: 10),
                    Text(
                      'Helio',
                      style: HelioText.display(
                        size: 34,
                        color: HelioColors.text,
                      ),
                    ),
                    Text(
                      'Solar production monitor',
                      style: HelioText.ui(
                        size: 14,
                        color: HelioColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _field(Icons.person_outline, 'Username', _user, false),
                    const SizedBox(height: 12),
                    _field(Icons.lock_outline, 'Password', _pass, true),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: HelioText.ui(
                            size: 13,
                            color: HelioColors.danger,
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Sign in'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.settings_ethernet,
                          size: 14,
                          color: HelioColors.textTertiary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            base.replaceFirst('http://', ''),
                            style: HelioText.ui(
                              size: 12,
                              color: HelioColors.textTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    IconData icon,
    String hint,
    TextEditingController c,
    bool obscure,
  ) {
    return TextField(
      controller: c,
      obscureText: obscure,
      onSubmitted: obscure ? (_) => _submit() : null,
      style: HelioText.ui(size: 15),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, size: 20, color: HelioColors.textSecondary),
        hintText: hint,
      ),
    );
  }
}
