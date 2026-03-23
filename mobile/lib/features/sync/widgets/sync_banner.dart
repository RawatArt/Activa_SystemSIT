import 'package:flutter/material.dart';
import '../services/sync_engine.dart';

/// Displays a sync status banner driven by [SyncEngine.progressNotifier].
///
/// - Yellow when there are pending items being synced.
/// - Green briefly when the last sync completed successfully.
/// - Hidden when there is nothing to show.
class SyncBanner extends StatelessWidget {
  final ValueNotifier<SyncProgress> progressNotifier;

  const SyncBanner({super.key, required this.progressNotifier});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SyncProgress>(
      valueListenable: progressNotifier,
      builder: (context, progress, _) {
        if (!progress.isSyncing && !progress.lastSyncSucceeded) {
          return const SizedBox.shrink();
        }

        final isSyncing = progress.isSyncing;
        final color = isSyncing ? Colors.amber.shade700 : Colors.green.shade600;
        final message = isSyncing
            ? 'กำลังซิงค์ (${progress.current}/${progress.total})...'
            : 'ซิงค์สำเร็จแล้ว';

        return Material(
          color: color,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    isSyncing ? Icons.sync : Icons.check_circle_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
