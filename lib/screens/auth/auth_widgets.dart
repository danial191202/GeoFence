import 'package:flutter/material.dart';

// ============================================================
// GeoMap authentication design system (UniMAP navy / white / orange)
// ============================================================

class AuthColors {
  AuthColors._();
  static const navy = Color(0xFF0B1F3A);
  static const navyLight = Color(0xFF17345F);
  static const orange = Color(0xFFF7931E);
  static const background = Color(0xFFF1F4F9);
  static const text = Color(0xFF16213A);
  static const muted = Color(0xFF66748A);
  static const border = Color(0xFFD5DCE8);
  static const error = Color(0xFFC62828);
  static const success = Color(0xFF1B8E2D);
}

// ------------------------------------------------------------
// Validators (same rules as the Spring Boot backend)
// ------------------------------------------------------------

class AuthValidators {
  AuthValidators._();

  static final RegExp _email = RegExp(r'^[\w.+\-]+@[\w\-]+(\.[\w\-]+)+$');

  static String? required(String? v, String label) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Guard email is required';
    if (!_email.hasMatch(v.trim())) return 'Enter a valid email address';
    return null;
  }

  /// Returns the first unmet password rule, or null when the password is OK.
  static String? passwordPolicy(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 8) return 'Use at least 8 characters';
    if (v.length > 64) return 'Use at most 64 characters';
    if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Add an uppercase letter';
    if (!RegExp(r'[a-z]').hasMatch(v)) return 'Add a lowercase letter';
    if (!RegExp(r'\d').hasMatch(v)) return 'Add a number';
    return null;
  }

  static String? confirm(String? v, String original) {
    if (v == null || v.isEmpty) return 'Please confirm your password';
    if (v != original) return 'Passwords do not match';
    return null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'Phone number is required';
    final raw = v.trim();
    if (!RegExp(r'^[0-9+\-\s()]+$').hasMatch(raw)) {
      return 'Use digits only, e.g. 012-3456789';
    }
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('60') && d.length >= 10) d = '0${d.substring(2)}';
    if (!RegExp(r'^0\d{8,10}$').hasMatch(d)) {
      return 'Enter a valid phone number, e.g. 012-3456789';
    }
    return null;
  }
}

// ------------------------------------------------------------
// Page scaffold: navy header with orange diagonal stripes,
// white form card that overlaps the header.
// ------------------------------------------------------------

class AuthScaffold extends StatelessWidget {
  final Widget child;

  /// Full header (logo + GeoMap + Security Guard Portal) for the login page.
  /// Compact header (back button + title) for the other pages.
  final bool compact;
  final String? title;
  final String? subtitle;

  const AuthScaffold({
    super.key,
    required this.child,
    this.compact = false,
    this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final headerContentHeight = compact ? 124.0 : 168.0;
    const gapBelowHeader = 22.0;
    const overlap = 40.0;
    final cardTop = 14 + headerContentHeight + gapBelowHeader;
    final backgroundHeight = cardTop + overlap;

    return Scaffold(
      backgroundColor: AuthColors.background,
      resizeToAvoidBottomInset: true,
      body: ColoredBox(
        color: AuthColors.navy,
        child: SafeArea(
          child: ColoredBox(
            color: AuthColors.background,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Stack(
                      children: [
                        // Header background
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: backgroundHeight,
                          child: const _HeaderBackground(),
                        ),
                        Column(
                          children: [
                            const SizedBox(height: 14),
                            SizedBox(
                              height: headerContentHeight,
                              child: compact
                                  ? _CompactHeader(
                                      title: title,
                                      subtitle: subtitle,
                                    )
                                  : const _BrandHeader(),
                            ),
                            const SizedBox(height: gapBelowHeader),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(
                                  22,
                                  24,
                                  22,
                                  22,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AuthColors.navy.withValues(
                                        alpha: 0.14,
                                      ),
                                      blurRadius: 24,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: child,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'GeoMap  •  UniMAP Campus Safety & Security',
                              style: TextStyle(
                                fontSize: 12,
                                color: AuthColors.muted,
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderBackground extends StatelessWidget {
  const _HeaderBackground();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      child: CustomPaint(
        painter: _StripePainter(),
        child: const SizedBox.expand(),
      ),
    );
  }
}

/// Navy gradient with the orange diagonal stripes from the DMDC banner.
class _StripePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AuthColors.navy, AuthColors.navyLight],
        ).createShader(rect),
    );

    final w = size.width;
    final h = size.height;

    // Wide orange band, top-left corner
    final band = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.34, 0)
      ..lineTo(0, h * 0.50)
      ..close();
    canvas.drawPath(band, Paint()..color = AuthColors.orange);

    // Thin white stripe next to it
    final stripe = Path()
      ..moveTo(w * 0.38, 0)
      ..lineTo(w * 0.42, 0)
      ..lineTo(0, h * 0.62)
      ..lineTo(0, h * 0.55)
      ..close();
    canvas.drawPath(
      stripe,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );

    // Faint orange accent, bottom-right
    final accent = Path()
      ..moveTo(w, h * 0.55)
      ..lineTo(w, h)
      ..lineTo(w * 0.80, h)
      ..close();
    canvas.drawPath(
      accent,
      Paint()..color = AuthColors.orange.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Shield-with-pin emblem used as the GeoMap logo.
class GeoMapLogo extends StatelessWidget {
  final double size;
  const GeoMapLogo({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AuthColors.orange, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.shield_rounded, size: size * 0.62, color: AuthColors.navy),
          Padding(
            padding: EdgeInsets.only(bottom: size * 0.02),
            child: Icon(
              Icons.location_on_rounded,
              size: size * 0.30,
              color: AuthColors.orange,
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GeoMapLogo(size: 72),
        SizedBox(height: 10),
        Text(
          'GeoMap',
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        SizedBox(height: 2),
        Text(
          'Universiti Malaysia Perlis (UniMAP)',
          style: TextStyle(color: Colors.white70, fontSize: 12.5),
        ),
      ],
    );
  }
}

class _CompactHeader extends StatelessWidget {
  final String? title;
  final String? subtitle;
  const _CompactHeader({this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              title ?? '',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 2),
              child: Text(
                subtitle!,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// Form controls
// ------------------------------------------------------------

class AuthTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool isPassword;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final void Function(String)? onSubmitted;
  final void Function(String)? onChanged;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final String? hint;
  final int? maxLength;
  final FocusNode? focusNode;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.isPassword = false,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onSubmitted,
    this.onChanged,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.hint,
    this.maxLength,
    this.focusNode,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  bool _obscure = true;

  OutlineInputBorder _border(Color c, [double w = 1.2]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: c, width: w),
  );

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      obscureText: widget.isPassword && _obscure,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      onFieldSubmitted: widget.onSubmitted,
      onChanged: widget.onChanged,
      maxLength: widget.maxLength,
      autocorrect: false,
      enableSuggestions: !widget.isPassword,
      style: const TextStyle(fontSize: 15.5, color: AuthColors.text),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        counterText: '',
        filled: true,
        fillColor: const Color(0xFFF7F9FC),
        prefixIcon: Icon(widget.icon, color: AuthColors.navyLight),
        suffixIcon: widget.isPassword
            ? IconButton(
                tooltip: _obscure ? 'Show password' : 'Hide password',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AuthColors.muted,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        enabledBorder: _border(AuthColors.border),
        focusedBorder: _border(AuthColors.navy, 1.8),
        errorBorder: _border(AuthColors.error),
        focusedErrorBorder: _border(AuthColors.error, 1.8),
        disabledBorder: _border(AuthColors.border),
      ),
    );
  }
}

class AuthButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  const AuthButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AuthColors.navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AuthColors.navy.withValues(alpha: 0.75),
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(label),
                ],
              ),
      ),
    );
  }
}

enum BannerType { error, success, info }

class AuthBanner extends StatelessWidget {
  final String message;
  final BannerType type;

  const AuthBanner({
    super.key,
    required this.message,
    this.type = BannerType.error,
  });

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    switch (type) {
      case BannerType.success:
        color = AuthColors.success;
        icon = Icons.check_circle_rounded;
        break;
      case BannerType.info:
        color = AuthColors.navyLight;
        icon = Icons.info_rounded;
        break;
      case BannerType.error:
        color = AuthColors.error;
        icon = Icons.error_rounded;
        break;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontSize: 13.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// Live checklist under the "create password" field.
class PasswordRules extends StatelessWidget {
  final String password;
  const PasswordRules({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final rules = <(String, bool)>[
      ('8+ characters', password.length >= 8),
      ('Uppercase', RegExp(r'[A-Z]').hasMatch(password)),
      ('Lowercase', RegExp(r'[a-z]').hasMatch(password)),
      ('Number', RegExp(r'\d').hasMatch(password)),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final r in rules)
          Chip(
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: r.$2
                ? AuthColors.success.withValues(alpha: 0.10)
                : const Color(0xFFF1F3F7),
            side: BorderSide.none,
            avatar: Icon(
              r.$2 ? Icons.check_circle : Icons.circle_outlined,
              size: 16,
              color: r.$2 ? AuthColors.success : AuthColors.muted,
            ),
            label: Text(
              r.$1,
              style: TextStyle(
                fontSize: 12,
                color: r.$2 ? AuthColors.success : AuthColors.muted,
              ),
            ),
          ),
      ],
    );
  }
}
