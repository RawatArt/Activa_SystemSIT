import 'package:flutter/material.dart';
import '../features/app_init/widgets/app_initializer.dart';

/// Helper for showing date pickers that respect the active academic year's
/// [startDate], preventing users from selecting dates before the year began.
class DatePickerHelper {
  DatePickerHelper._();

  /// Shows a [showDatePicker] dialog with [firstDate] locked to [startDate].
  ///
  /// [startDate] must be a valid "YYYY-MM-DD" string.
  /// [lastDate] defaults to [DateTime.now()] when not provided.
  static Future<DateTime?> showActivityDatePicker(
    BuildContext context, {
    required String startDate,
    DateTime? initialDate,
    DateTime? lastDate,
  }) {
    final first = DateTime.parse(startDate);
    final last = lastDate ?? DateTime.now();
    final initial = initialDate ?? last;

    // Clamp initial date within [first, last]
    final clampedInitial = initial.isBefore(first)
        ? first
        : initial.isAfter(last)
            ? last
            : initial;

    return showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: first,
      lastDate: last,
    );
  }

  /// Convenience method that reads [startDate] and [endDate] from the nearest
  /// [AcademicYearScope] in the widget tree.
  ///
  /// Falls back to [DateTime(2000)] as [firstDate] if no scope is found.
  static Future<DateTime?> showActivityDatePickerFromContext(
    BuildContext context, {
    DateTime? initialDate,
  }) {
    final settings = AcademicYearScope.of(context);
    final startDate = settings?.startDate ?? '2000-01-01';
    final lastDate =
        settings != null ? DateTime.tryParse(settings.endDate) : null;

    return showActivityDatePicker(
      context,
      startDate: startDate,
      initialDate: initialDate,
      lastDate: lastDate,
    );
  }
}
