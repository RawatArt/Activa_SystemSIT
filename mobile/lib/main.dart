import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'core/theme/app_theme.dart';
import 'core/database/isar_service.dart';
import 'features/app_init/services/academic_year_service.dart';
import 'features/app_init/widgets/app_initializer.dart';
import 'features/auth/services/auth_service.dart';
import 'features/auth/services/auth_interceptor.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/force_password_change_screen.dart';
import 'features/dashboard/screens/dashboard_screen.dart';
import 'features/dashboard/services/dashboard_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await IsarService.instance.init();

  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
  final authService = AuthService(dio: dio);
  dio.interceptors.add(AuthInterceptor(authService));

  final academicYearService = AcademicYearService(dio: dio);
  final dashboardService = DashboardService(dio: dio);

  runApp(
    AppInitializer(
      service: academicYearService,
      child: ActivaApp(
        authService: authService,
        dashboardService: dashboardService,
      ),
    ),
  );
}

class ActivaApp extends StatelessWidget {
  final AuthService authService;
  final DashboardService dashboardService;

  const ActivaApp({
    super.key,
    required this.authService,
    required this.dashboardService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Activa',
      theme: AppTheme.lightTheme,
      routerConfig: _buildRouter(authService, dashboardService),
      debugShowCheckedModeBanner: false,
    );
  }
}

GoRouter _buildRouter(AuthService authService, DashboardService dashboardService) => GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) =>
              LoginScreen(authService: authService),
        ),
        GoRoute(
          path: '/force-password-change',
          builder: (context, state) =>
              ForcePasswordChangeScreen(authService: authService),
        ),
        GoRoute(
          path: '/dashboard',
          builder: (context, state) =>
              DashboardScreen(dashboardService: dashboardService),
        ),
      ],
    );
