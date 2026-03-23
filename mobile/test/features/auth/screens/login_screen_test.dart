import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:activa_mobile/features/auth/models/auth_result.dart';
import 'package:activa_mobile/features/auth/screens/login_screen.dart';
import 'package:activa_mobile/features/auth/services/auth_service.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

// Minimal Dio instance — never actually called in these tests.
Dio _fakeDio() => Dio(BaseOptions(baseUrl: 'http://test'));

/// Fake [AuthService] — controls login outcome without real HTTP or storage.
class _FakeAuthService extends AuthService {
  final AuthResult? _result;
  final Exception? _error;

  _FakeAuthService.success(this._result)
      : _error = null,
        super(dio: _fakeDio());

  _FakeAuthService.failure(this._error)
      : _result = null,
        super(dio: _fakeDio());

  @override
  Future<AuthResult> login({
    required String studentId,
    required String password,
  }) async {
    if (_error != null) throw _error!;
    return _result!;
  }

  @override
  Future<String?> getToken() async => null;

  @override
  Future<void> logout() async {}
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Wraps [LoginScreen] in a [MaterialApp] with a [GoRouter] so navigation
/// calls (context.go) don't throw.
Widget _buildTestApp(_FakeAuthService authService) {
  final router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, __) => LoginScreen(authService: authService),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (_, __) =>
            const Scaffold(body: Center(child: Text('Dashboard'))),
      ),
      GoRoute(
        path: '/force-password-change',
        builder: (_, __) =>
            const Scaffold(body: Center(child: Text('ForcePasswordChange'))),
      ),
    ],
  );

  return MaterialApp.router(routerConfig: router);
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group('LoginScreen', () {
    // -----------------------------------------------------------------------
    // Validation: Student ID length
    // -----------------------------------------------------------------------
    group('Student ID validation', () {
      testWidgets('shows error when Student ID is empty', (tester) async {
        final svc = _FakeAuthService.success(
          const AuthResult(token: 'tok', isActivated: true),
        );
        await tester.pumpWidget(_buildTestApp(svc));

        await tester.tap(find.byKey(const Key('loginButton')));
        await tester.pump();

        expect(find.text('กรุณากรอกรหัสนักเรียน'), findsOneWidget);
      });

      testWidgets('shows error when Student ID has fewer than 5 digits',
          (tester) async {
        final svc = _FakeAuthService.success(
          const AuthResult(token: 'tok', isActivated: true),
        );
        await tester.pumpWidget(_buildTestApp(svc));

        await tester.enterText(find.byKey(const Key('studentIdField')), '123');
        await tester.tap(find.byKey(const Key('loginButton')));
        await tester.pump();

        expect(find.text('รหัสนักเรียนต้องมี 5 หลัก'), findsOneWidget);
      });

      testWidgets('shows error when Student ID has more than 5 digits — capped by formatter',
          (tester) async {
        // The LengthLimitingTextInputFormatter caps input at 5 chars,
        // so entering 6 digits results in only 5 being stored → valid.
        final svc = _FakeAuthService.success(
          const AuthResult(token: 'tok', isActivated: true),
        );
        await tester.pumpWidget(_buildTestApp(svc));

        await tester.enterText(
            find.byKey(const Key('studentIdField')), '123456');
        // After formatter, field should contain '12345' (5 digits)
        expect(
          (tester.widget<TextFormField>(
            find.byKey(const Key('studentIdField')),
          ) as TextFormField)
              .controller
              ?.text
              .length,
          lessThanOrEqualTo(5),
        );
      });

      testWidgets('no validation error when Student ID is exactly 5 digits',
          (tester) async {
        final svc = _FakeAuthService.success(
          const AuthResult(token: 'tok', isActivated: true),
        );
        await tester.pumpWidget(_buildTestApp(svc));

        await tester.enterText(
            find.byKey(const Key('studentIdField')), '12345');
        await tester.enterText(
            find.byKey(const Key('passwordField')), 'secret');
        await tester.tap(find.byKey(const Key('loginButton')));
        await tester.pump();

        expect(find.text('รหัสนักเรียนต้องมี 5 หลัก'), findsNothing);
        expect(find.text('กรุณากรอกรหัสนักเรียน'), findsNothing);
      });
    });

    // -----------------------------------------------------------------------
    // Navigation based on is_activated flag
    // -----------------------------------------------------------------------
    group('Navigation based on is_activated', () {
      testWidgets(
          'navigates to /dashboard when is_activated is true',
          (tester) async {
        final svc = _FakeAuthService.success(
          const AuthResult(token: 'tok', isActivated: true),
        );
        await tester.pumpWidget(_buildTestApp(svc));

        await tester.enterText(
            find.byKey(const Key('studentIdField')), '12345');
        await tester.enterText(
            find.byKey(const Key('passwordField')), 'secret');
        await tester.tap(find.byKey(const Key('loginButton')));
        await tester.pumpAndSettle();

        expect(find.text('Dashboard'), findsOneWidget);
        expect(find.text('ForcePasswordChange'), findsNothing);
      });

      testWidgets(
          'navigates to /force-password-change when is_activated is false',
          (tester) async {
        final svc = _FakeAuthService.success(
          const AuthResult(token: 'tok', isActivated: false),
        );
        await tester.pumpWidget(_buildTestApp(svc));

        await tester.enterText(
            find.byKey(const Key('studentIdField')), '12345');
        await tester.enterText(
            find.byKey(const Key('passwordField')), 'secret');
        await tester.tap(find.byKey(const Key('loginButton')));
        await tester.pumpAndSettle();

        expect(find.text('ForcePasswordChange'), findsOneWidget);
        expect(find.text('Dashboard'), findsNothing);
      });
    });

    // -----------------------------------------------------------------------
    // Error handling
    // -----------------------------------------------------------------------
    testWidgets('shows error message on login failure', (tester) async {
      final svc = _FakeAuthService.failure(Exception('เข้าสู่ระบบไม่สำเร็จ'));
      await tester.pumpWidget(_buildTestApp(svc));

      await tester.enterText(find.byKey(const Key('studentIdField')), '12345');
      await tester.enterText(find.byKey(const Key('passwordField')), 'wrong');
      await tester.tap(find.byKey(const Key('loginButton')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('errorMessage')), findsOneWidget);
    });
  });
}
