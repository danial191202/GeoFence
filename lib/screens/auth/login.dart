import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import 'auth_widgets.dart';
import 'forgot_password.dart';
import 'register.dart';

/// Security Guard Portal – login.
///
/// On success AuthService.session is set, and AuthGate swaps this screen for
/// the GeoMap home screen automatically.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _rememberMe = false;
  bool _loading = false;
  String? _error;
  String? _notice; // e.g. "session expired"

  @override
  void initState() {
    super.initState();
    if (AuthService.instance.consumeSessionExpiredNotice()) {
      _notice = 'Your session has expired. Please log in again.';
    }
    _loadRememberedEmail();
  }

  Future<void> _loadRememberedEmail() async {
    final email = await AuthService.instance.rememberedEmail();
    if (!mounted || email == null || email.isEmpty) return;
    setState(() {
      _emailCtrl.text = email;
      _rememberMe = true;
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return; // prevent repeated submissions
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _loading = true;
      _error = null;
      _notice = null;
    });

    try {
      await AuthService.instance.login(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        rememberMe: _rememberMe,
      );
      // Success: AuthGate reacts to AuthService.session and shows the home screen.
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unexpected error. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openRegister() async {
    final result = await Navigator.of(context).push<Map<String, String>>(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
    _handleResult(result);
  }

  Future<void> _openForgot() async {
    final result = await Navigator.of(context).push<Map<String, String>>(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(initialEmail: _emailCtrl.text),
      ),
    );
    _handleResult(result);
  }

  void _handleResult(Map<String, String>? result) {
    if (!mounted || result == null) return;
    setState(() {
      final email = result['email'];
      if (email != null && email.isNotEmpty) _emailCtrl.text = email;
      _passwordCtrl.clear();
      _error = null;
    });
    final message = result['message'];
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Welcome back',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AuthColors.text,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Security Guard Portal',
                style: TextStyle(
                  fontSize: 14,
                  color: AuthColors.orange,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 18),
              if (_notice != null) ...[
                AuthBanner(message: _notice!, type: BannerType.info),
                const SizedBox(height: 14),
              ],
              if (_error != null) ...[
                AuthBanner(message: _error!),
                const SizedBox(height: 14),
              ],
              AuthTextField(
                controller: _emailCtrl,
                label: 'Guard Email',
                icon: Icons.badge_outlined,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                enabled: !_loading,
                validator: AuthValidators.email,
                onSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              const SizedBox(height: 14),
              AuthTextField(
                controller: _passwordCtrl,
                focusNode: _passwordFocus,
                label: 'Password',
                icon: Icons.lock_outline_rounded,
                isPassword: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                enabled: !_loading,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Password is required' : null,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: _loading
                          ? null
                          : () => setState(() => _rememberMe = !_rememberMe),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _rememberMe,
                            activeColor: AuthColors.navy,
                            visualDensity: VisualDensity.compact,
                            onChanged: _loading
                                ? null
                                : (v) =>
                                    setState(() => _rememberMe = v ?? false),
                          ),
                          const Flexible(
                            child: Text(
                              'Remember Me',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: AuthColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loading ? null : _openForgot,
                    style: TextButton.styleFrom(
                      foregroundColor: AuthColors.orange,
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    child: const Text('Forgot Password?'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AuthButton(
                label: 'Login',
                icon: Icons.login_rounded,
                loading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'New guard? ',
                    style: TextStyle(color: AuthColors.muted, fontSize: 14),
                  ),
                  GestureDetector(
                    onTap: _loading ? null : _openRegister,
                    child: const Text(
                      'Create Account',
                      style: TextStyle(
                        color: AuthColors.orange,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
