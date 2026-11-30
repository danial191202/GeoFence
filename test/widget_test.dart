// Smoke tests for the GeoMap authentication UI.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:geofence_checkin/screens/auth/auth_widgets.dart';
import 'package:geofence_checkin/screens/auth/login.dart';

void main() {
  testWidgets('Login screen shows the guard portal fields', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pump();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Security Guard Portal'), findsOneWidget);
    expect(find.text('Remember Me'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
  });

  group('AuthValidators', () {
    test('email', () {
      expect(AuthValidators.email(''), isNotNull);
      expect(AuthValidators.email('not-an-email'), isNotNull);
      expect(AuthValidators.email('malik.guard@gmail.com'), isNull);
    });

    test('password policy', () {
      expect(AuthValidators.passwordPolicy('short1A'), isNotNull);
      expect(AuthValidators.passwordPolicy('alllowercase1'), isNotNull);
      expect(AuthValidators.passwordPolicy('NoDigitsHere'), isNotNull);
      expect(AuthValidators.passwordPolicy('Guard1234'), isNull);
    });

    test('confirm password', () {
      expect(AuthValidators.confirm('abc', 'abd'), isNotNull);
      expect(AuthValidators.confirm('abc', 'abc'), isNull);
    });

    test('phone', () {
      expect(AuthValidators.phone('017-2272659'), isNull);
      expect(AuthValidators.phone('+60 17-227 2659'), isNull);
      expect(AuthValidators.phone('12345'), isNotNull);
      expect(AuthValidators.phone('abc'), isNotNull);
    });
  });
}
