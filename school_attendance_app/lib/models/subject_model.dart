class SubjectModel {
  final int id;
  final String code;
  final String name;
  final String? description;
  final double coefficient;
  final int? assignmentsCount;

  SubjectModel({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.coefficient,
    this.assignmentsCount,
  });

  factory SubjectModel.fromJson(Map<String, dynamic> json) {
    return SubjectModel(
      id: json['id'] ?? 0,
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      coefficient: double.tryParse(json['coefficient']?.toString() ?? '1.0') ?? 1.0,
      assignmentsCount: json['assignments_count'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'description': description,
      'coefficient': coefficient,
      'assignments_count': assignmentsCount,
    };
  }
}
