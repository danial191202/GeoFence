import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import 'auth_widgets.dart';

/// Forgot password.
///
/// Step 1  "Request reset": the guard asks for a reset. The backend creates a
///         PENDING request that an administrator approves or rejects.
///         The reply is always the same, so it never reveals whether the
///         e-mail exists.
/// Step 2  "I have a code": after approval the admin gives the guard a
///         one-time code. The guard enters it here with a new password.
class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _requestFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();

  late final TextEditingController _emailCtrl;
  final _codeCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  int _mode = 0; // 0 = request, 1 = enter code
  bool _loading = false;
  String? _error;
  String? _submittedMessage; // confirmation after step 1

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _newPasswordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitRequest() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!(_requestFormKey.currentState?.validate() ?? false)) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final message =
          await AuthService.instance.requestPasswordReset(_emailCtrl.text);
      if (!mounted) return;
      setState(() => _submittedMessage = message);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitReset() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!(_resetFormKey.currentState?.validate() ?? false)) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final message = await AuthService.instance.resetPassword(
        email: _emailCtrl.text,
        resetCode: _codeCtrl.text,
        newPassword: _newPasswordCtrl.text,
        confirmPassword: _confirmCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(<String, String>{
        'email': _emailCtrl.text.trim(),
        'message': message,
      });
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  void _switchMode(int mode) {
    setState(() {
      _mode = mode;
      _error = null;
      _submittedMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      compact: true,
      title: 'Forgot Password',
      subtitle: 'Reset requests are approved by your administrator',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('Request reset')),
              ButtonSegment(value: 1, label: Text('I have a code')),
            ],
            selected: {_mode},
            onSelectionChanged:
                _loading ? null : (s) => _switchMode(s.first),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: AuthColors.navy,
              selectedForegroundColor: Colors.white,
              foregroundColor: AuthColors.navy,
            ),
          ),
          const SizedBox(height: 20),
          if (_error != null) ...[
            AuthBanner(message: _error!),
            const SizedBox(height: 14),
          ],
          if (_mode == 0) _buildRequest() else _buildReset(),
        ],
      ),
    );
  }

  Widget _buildRequest() {
    if (_submittedMessage != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthBanner(message: _submittedMessage!, type: BannerType.success),
          const SizedBox(height: 14),
          const AuthBanner(
            type: BannerType.info,
            message: 'Once your administrator approves the request, they will '
                'give you a one-time code. Choose "I have a code" above to '
                'set a new password.',
          ),
          const SizedBox(height: 18),
          AuthButton(
            label: 'Back to Login',
            icon: Icons.arrow_back_rounded,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }

    return Form(
      key: _requestFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Enter your registered Guard Email and submit a request.',
            style: TextStyle(color: AuthColors.muted, fontSize: 14),
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _emailCtrl,
            label: 'Guard Email',
            icon: Icons.badge_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            enabled: !_loading,
            validator: AuthValidators.email,
            onSubmitted: (_) => _submitRequest(),
          ),
          const SizedBox(height: 20),
          AuthButton(
            label: 'Submit Request',
            icon: Icons.send_rounded,
            loading: _loading,
            onPressed: _submitRequest,
          ),
        ],
      ),
    );
  }

  Widget _buildReset() {
    return Form(
      key: _resetFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Enter the one-time code from your administrator and choose a '
            'new password.',
            style: TextStyle(color: AuthColors.muted, fontSize: 14),
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _emailCtrl,
            label: 'Guard Email',
            icon: Icons.badge_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            enabled: !_loading,
            validator: AuthValidators.email,
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _codeCtrl,
            label: 'Reset Code',
            icon: Icons.vpn_key_outlined,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            enabled: !_loading,
            maxLength: 20,
            validator: (v) => AuthValidators.required(v, 'Reset code'),
          ),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _newPasswordCtrl,
            label: 'New Password',
            icon: Icons.lock_outline_rounded,
            isPassword: true,
            textInputAction: TextInputAction.next,
            enabled: !_loading,
            validator: AuthValidators.passwordPolicy,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          PasswordRules(password: _newPasswordCtrl.text),
          const SizedBox(height: 14),
          AuthTextField(
            controller: _confirmCtrl,
            label: 'Confirm New Password',
            icon: Icons.lock_reset_rounded,
            isPassword: true,
            textInputAction: TextInputAction.done,
            enabled: !_loading,
            validator: (v) =>
                AuthValidators.confirm(v, _newPasswordCtrl.text),
            onSubmitted: (_) => _submitReset(),
          ),
          const SizedBox(height: 20),
          AuthButton(
            label: 'Reset Password',
            icon: Icons.check_rounded,
            loading: _loading,
            onPressed: _submitReset,
          ),
        ],
      ),
    );
  }
}
