import 'package:flutter/material.dart';
import '../../../core/models/academic_year_settings.dart';
import '../services/academic_year_service.dart';

/// InheritedWidget that makes [AcademicYearSettings] available down the tree.
class AcademicYearScope extends InheritedWidget {
  final AcademicYearSettings settings;

  const AcademicYearScope({
    super.key,
    required this.settings,
    required super.child,
  });

  static AcademicYearSettings? of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AcademicYearScope>()
        ?.settings;
  }

  @override
  bool updateShouldNotify(AcademicYearScope oldWidget) =>
      settings != oldWidget.settings;
}

/// Wraps the app and fetches the active academic year on startup.
/// Shows a loading indicator while fetching, an error screen on failure,
/// and renders [child] (wrapped in [AcademicYearScope]) on success.
class AppInitializer extends StatefulWidget {
  final Widget child;
  final AcademicYearService service;

  const AppInitializer({
    super.key,
    required this.child,
    required this.service,
  });

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  AcademicYearSettings? _settings;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await widget.service.fetchActiveAcademicYear();
      if (mounted) {
        setState(() {
          _settings = settings;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_error != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'ไม่สามารถโหลดข้อมูลปีการศึกษาได้',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _fetch,
                    icon: const Icon(Icons.refresh),
                    label: const Text('ลองใหม่'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return AcademicYearScope(
      settings: _settings!,
      child: widget.child,
    );
  }
}
