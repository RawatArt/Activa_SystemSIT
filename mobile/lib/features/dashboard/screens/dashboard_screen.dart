import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../activity/widgets/exercise_activity_form.dart';
import '../../activity/widgets/general_activity_form.dart';
import '../../activity/widgets/reading_activity_form.dart';
import '../../sync/services/sync_engine.dart';
import '../../sync/widgets/sync_banner.dart';
import '../models/dashboard_data.dart';
import '../services/dashboard_service.dart';
import '../widgets/activity_donut_chart.dart';

class DashboardScreen extends StatefulWidget {
  final DashboardService dashboardService;

  /// Optional [SyncEngine] — when provided, the [SyncBanner] is shown.
  final SyncEngine? syncEngine;

  const DashboardScreen({
    super.key,
    required this.dashboardService,
    this.syncEngine,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardData? _data;
  bool _loading = true;
  String? _error;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _listenConnectivity();
    _fetchDashboard();
  }

  void _listenConnectivity() {
    Connectivity().onConnectivityChanged.listen((result) {
      final offline = result == ConnectivityResult.none;
      if (mounted) setState(() => _isOffline = offline);
    });
  }

  Future<void> _fetchDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.dashboardService.fetchDashboard();
      if (mounted) setState(() { _data = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _openActivityTypeSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const _ActivityTypeSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.primary,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _data?.studentName ?? 'กำลังโหลด...',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_data != null)
              Text(
                _data!.classroom,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
          ],
        ),
        actions: [
          if (_isOffline)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Chip(
                label: const Text(
                  'Offline',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
                backgroundColor: AppTheme.secondary,
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: _openActivityTypeSheet,
        backgroundColor: AppTheme.secondary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildBody() {
    final banner = widget.syncEngine != null
        ? SyncBanner(progressNotifier: widget.syncEngine!.progressNotifier)
        : null;

    if (_loading) {
      return Column(
        children: [
          if (banner != null) banner,
          const Expanded(child: Center(child: CircularProgressIndicator())),
        ],
      );
    }
    if (_error != null) {
      return Column(
        children: [
          if (banner != null) banner,
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _fetchDashboard,
                    icon: const Icon(Icons.refresh),
                    label: const Text('ลองใหม่'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    final categories = _data!.categories;

    return Column(
      children: [
        if (banner != null) banner,
        Expanded(
          child: RefreshIndicator(
            onRefresh: _fetchDashboard,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ความคืบหน้ากิจกรรม',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                  ),
                  const SizedBox(height: 24),
                  // 4 donut charts in a 2x2 grid
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.1,
                    children: categories
                        .take(4)
                        .map((c) => Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: ActivityDonutChart(category: c),
                              ),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bottom sheet for selecting activity type
class _ActivityTypeSheet extends StatelessWidget {
  const _ActivityTypeSheet();

  @override
  Widget build(BuildContext context) {
    final types = [
      (Icons.star_outline, 'กิจกรรมทั่วไป', const GeneralActivityForm()),
      (Icons.menu_book_outlined, 'การอ่าน', const ReadingActivityForm()),
      (Icons.fitness_center_outlined, 'การออกกำลังกาย', const ExerciseActivityForm()),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'เลือกประเภทกิจกรรม',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary,
                ),
          ),
          const SizedBox(height: 12),
          ...types.map(
            (t) => ListTile(
              leading: Icon(t.$1, color: AppTheme.primary),
              title: Text(t.$2),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => t.$3),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
