/// Model for a single activity category progress returned by GET /api/v1/dashboard
class CategoryProgress {
  final int activityTypeId;
  final String name;
  final double completed; // hours completed
  final double target;    // hours target

  const CategoryProgress({
    required this.activityTypeId,
    required this.name,
    required this.completed,
    required this.target,
  });

  double get percentage => target > 0 ? (completed / target).clamp(0.0, 1.0) : 0.0;

  factory CategoryProgress.fromJson(Map<String, dynamic> json) {
    return CategoryProgress(
      activityTypeId: json['activity_type_id'] as int,
      name: json['name'] as String,
      completed: (json['completed'] as num).toDouble(),
      target: (json['target'] as num).toDouble(),
    );
  }
}

/// Top-level dashboard response model
class DashboardData {
  final String studentName;
  final String classroom;
  final List<CategoryProgress> categories;

  const DashboardData({
    required this.studentName,
    required this.classroom,
    required this.categories,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      studentName: json['student_name'] as String,
      classroom: json['classroom'] as String,
      categories: (json['categories'] as List<dynamic>)
          .map((e) => CategoryProgress.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
