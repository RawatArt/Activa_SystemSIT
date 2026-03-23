class AcademicYearSettings {
  final int id;
  final String startDate;
  final String endDate;
  final bool isActive;

  const AcademicYearSettings({
    required this.id,
    required this.startDate,
    required this.endDate,
    required this.isActive,
  });

  factory AcademicYearSettings.fromJson(Map<String, dynamic> json) {
    return AcademicYearSettings(
      id: json['id'] as int,
      startDate: json['start_date'] as String,
      endDate: json['end_date'] as String,
      isActive: json['is_active'] as bool,
    );
  }
}
