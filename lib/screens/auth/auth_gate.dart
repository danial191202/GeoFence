import 'package:flutter/material.dart';

import '../../models/guard_model.dart';
import '../../services/auth_service.dart';
import 'auth_widgets.dart';
import 'login.dart';

/// Root widget: restores a remembered session, then shows either the
/// Login screen or the GeoMap home screen depending on AuthService.session.
class AuthGate extends StatefulWidget {
  /// Builds the home screen for the logged-in guard.
  final Widget Function(BuildContext context, SecurityGuard guard) homeBuilder;

  const AuthGate({super.key, required this.homeBuilder});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    AuthService.instance.session.addListener(_onSessionChanged);
    AuthService.instance.restoreSession().whenComplete(() {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    AuthService.instance.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  /// When the user logs out (or the token expires) close any open dialogs or
  /// sheets so the Login screen is what they see.
  void _onSessionChanged() {
    if (AuthService.instance.session.value != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const _SplashScreen();

    return ValueListenableBuilder<AuthSession?>(
      valueListenable: AuthService.instance.session,
      builder: (context, session, _) {
        if (session == null) return const LoginScreen();
        return KeyedSubtree(
          key: ValueKey('guard-${session.guard.guardId}'),
          child: widget.homeBuilder(context, session.guard),
        );
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AuthColors.navy,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GeoMapLogo(size: 84),
            SizedBox(height: 16),
            Text(
              'GeoMap',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 24),
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: AuthColors.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
