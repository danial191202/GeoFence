import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import 'auth_widgets.dart';

/// Guard registration.
///
/// Only guards that an administrator already created in SECURITY_GUARD can
/// register: the backend verifies guard number, full name, e-mail and phone
/// against that record before it creates the account.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _guardNumberCtrl = TextEditingController();
  final _fullNameCtrl = TextEditingController();
  final _nicknameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _guardNumberCtrl.dispose();
    _fullNameCtrl.dispose();
    _nicknameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final message = await AuthService.instance.register(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        confirmPassword: _confirmCtrl.text,
        guardNumber: _guardNumberCtrl.text,
        fullName: _fullNameCtrl.text,
        nickname: _nicknameCtrl.text,
        phoneNumber: _phoneCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(<String, String>{
        'email': _emailCtrl.text.trim(),
        'message': message,
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unexpected error. Please try again.');
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      compact: true,
      title: 'Create Account',
      subtitle: 'Guard registration',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthBanner(
              type: BannerType.info,
              message: 'Only guards registered by your administrator can '
                  'create an account. Your details must match your guard record.',
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              AuthBanner(message: _error!),
              const SizedBox(height: 14),
            ],
            AuthTextField(
              controller: _emailCtrl,
              label: 'Guard Email (username)',
              icon: Icons.badge_outlined,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              enabled: !_loading,
              validator: AuthValidators.email,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              controller: _passwordCtrl,
              label: 'Create Password',
              icon: Icons.lock_outline_rounded,
              isPassword: true,
              textInputAction: TextInputAction.next,
              enabled: !_loading,
              validator: AuthValidators.passwordPolicy,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            PasswordRules(password: _passwordCtrl.text),
            const SizedBox(height: 14),
            AuthTextField(
              controller: _confirmCtrl,
              label: 'Confirm Password',
              icon: Icons.lock_reset_rounded,
              isPassword: true,
              textInputAction: TextInputAction.next,
              enabled: !_loading,
              validator: (v) => AuthValidators.confirm(v, _passwordCtrl.text),
            ),
            const SizedBox(height: 14),
            AuthTextField(
              controller: _guardNumberCtrl,
              label: 'Guard Number',
              icon: Icons.confirmation_number_outlined,
              hint: 'e.g. 4123',
              textInputAction: TextInputAction.next,
              enabled: !_loading,
              maxLength: 20,
              validator: (v) => AuthValidators.required(v, 'Guard number'),
            ),
            const SizedBox(height: 14),
            AuthTextField(
              controller: _fullNameCtrl,
              label: 'Full Name',
              icon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              enabled: !_loading,
              maxLength: 100,
              validator: (v) => AuthValidators.required(v, 'Full name'),
            ),
            const SizedBox(height: 14),
            AuthTextField(
              controller: _nicknameCtrl,
              label: 'Nickname (optional)',
              icon: Icons.tag_faces_outlined,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              enabled: !_loading,
              maxLength: 50,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              controller: _phoneCtrl,
              label: 'Phone Number',
              icon: Icons.phone_outlined,
              hint: 'e.g. 012-3456789',
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              enabled: !_loading,
              validator: AuthValidators.phone,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            AuthButton(
              label: 'Create Account',
              icon: Icons.person_add_alt_1_rounded,
              loading: _loading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
