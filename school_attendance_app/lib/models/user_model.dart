class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final bool isActive;
  final Map<String, dynamic>? profile;
  final Map<String, dynamic>? studentProfile;
  final Map<String, dynamic>? teacherProfile;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    required this.isActive,
    this.profile,
    this.studentProfile,
    this.teacherProfile,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final role = json['role']?.toString() ?? '';
    final rawProfile = json['profile'] is Map ? Map<String, dynamic>.from(json['profile']) : null;

    // Récupération souple pour compatibilité avec UserResource ('profile') ou relations directes
    Map<String, dynamic>? studentData;
    if (json['student'] is Map) {
      studentData = Map<String, dynamic>.from(json['student']);
    } else if (rawProfile != null && (rawProfile['type'] == 'student' || role == 'etudiant')) {
      studentData = rawProfile;
    }

    Map<String, dynamic>? teacherData;
    if (json['teacher'] is Map) {
      teacherData = Map<String, dynamic>.from(json['teacher']);
    } else if (rawProfile != null && (rawProfile['type'] == 'teacher' || role == 'enseignant')) {
      teacherData = rawProfile;
    }

    return UserModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: role,
      phone: json['phone']?.toString(),
      isActive: json['is_active'] == true || json['is_active'] == 1 || json['is_active'] == '1',
      profile: rawProfile,
      studentProfile: studentData,
      teacherProfile: teacherData,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'phone': phone,
      'is_active': isActive,
      'profile': profile,
      'student': studentProfile,
      'teacher': teacherProfile,
    };
  }

  bool get isStudent => role == 'etudiant';
  bool get isTeacher => role == 'enseignant';
  bool get isDirector => role == 'directeur';

  int? get studentId => (studentProfile?['student_id'] ?? studentProfile?['id']) as int?;
  String? get studentNumber => (studentProfile?['student_number'] ?? studentProfile?['matricule'])?.toString();
  int? get teacherId => (teacherProfile?['teacher_id'] ?? teacherProfile?['id']) as int?;
  String? get teacherNumber => (teacherProfile?['teacher_number'] ?? teacherProfile?['matricule'])?.toString();
  String? get specialty => teacherProfile?['specialty']?.toString();

  String get roleDisplay {
    switch (role) {
      case 'etudiant':
        return 'Étudiant';
      case 'enseignant':
        return 'Enseignant';
      case 'directeur':
        return 'Directeur';
      default:
        return role;
    }
  }
}
