class SchoolClassModel {
  final int id;
  final String name;
  final String level;
  final String academicYear;
  final int? activeStudentsCount;
  final int? assignmentsCount;

  SchoolClassModel({
    required this.id,
    required this.name,
    required this.level,
    required this.academicYear,
    this.activeStudentsCount,
    this.assignmentsCount,
  });

  factory SchoolClassModel.fromJson(Map<String, dynamic> json) {
    return SchoolClassModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      level: json['level'] ?? '',
      academicYear: json['academic_year'] ?? '',
      activeStudentsCount: json['active_students_count'] ?? json['students_count'],
      assignmentsCount: json['assignments_count'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'level': level,
      'academic_year': academicYear,
      'active_students_count': activeStudentsCount,
      'assignments_count': assignmentsCount,
    };
  }
}
