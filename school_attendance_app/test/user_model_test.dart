import 'package:flutter_test/flutter_test.dart';
import 'package:school_attendance_app/models/user_model.dart';

void main() {
  group('UserModel - Tests de désérialisation et conformité API', () {
    test('Désérialisation profil Étudiant depuis UserResource (avec champ profile)', () {
      final json = {
        'id': 10,
        'name': 'Yasmine Bennani',
        'email': 'yasmine@schoolattendance.test',
        'role': 'etudiant',
        'phone': '+212600000001',
        'is_active': true,
        'profile': {
          'type': 'student',
          'student_id': 1,
          'student_number': 'ETU-2024-001',
          'birth_date': '2003-05-12',
        },
      };

      final user = UserModel.fromJson(json);

      expect(user.id, 10);
      expect(user.name, 'Yasmine Bennani');
      expect(user.isStudent, isTrue);
      expect(user.isTeacher, isFalse);
      expect(user.isDirector, isFalse);
      expect(user.roleDisplay, 'Étudiant');
      expect(user.studentId, 1);
      expect(user.studentNumber, 'ETU-2024-001');
      expect(user.profile?['birth_date'], '2003-05-12');
    });

    test('Désérialisation profil Enseignant depuis UserResource (avec champ profile)', () {
      final json = {
        'id': 20,
        'name': 'Prof. Martin',
        'email': 'prof.martin@schoolattendance.test',
        'role': 'enseignant',
        'phone': null,
        'is_active': true,
        'profile': {
          'type': 'teacher',
          'teacher_id': 5,
          'teacher_number': 'ENS-005',
          'specialty': 'Mathématiques',
        },
      };

      final user = UserModel.fromJson(json);

      expect(user.id, 20);
      expect(user.isTeacher, isTrue);
      expect(user.isStudent, isFalse);
      expect(user.roleDisplay, 'Enseignant');
      expect(user.teacherId, 5);
      expect(user.teacherNumber, 'ENS-005');
      expect(user.specialty, 'Mathématiques');
    });

    test('Désérialisation profil Directeur (sans objet profile ou profile null)', () {
      final json = {
        'id': 30,
        'name': 'Directeur Général',
        'email': 'directeur@schoolattendance.test',
        'role': 'directeur',
        'phone': null,
        'is_active': 1,
        'profile': null,
      };

      final user = UserModel.fromJson(json);

      expect(user.id, 30);
      expect(user.isDirector, isTrue);
      expect(user.roleDisplay, 'Directeur');
      expect(user.studentProfile, isNull);
      expect(user.teacherProfile, isNull);
      expect(user.studentId, isNull);
      expect(user.teacherId, isNull);
    });

    test('Rétrocompatibilité avec les clés directes student et teacher', () {
      final legacyStudent = UserModel.fromJson({
        'id': 1,
        'name': 'Legacy Student',
        'email': 'legacy@test.com',
        'role': 'etudiant',
        'is_active': true,
        'student': {
          'id': 99,
          'student_number': 'LEG-099',
        },
      });

      expect(legacyStudent.studentId, 99);
      expect(legacyStudent.studentNumber, 'LEG-099');
    });

    test('Tolérance aux valeurs nulles ou types inattendus', () {
      final emptyUser = UserModel.fromJson({});
      expect(emptyUser.id, 0);
      expect(emptyUser.name, '');
      expect(emptyUser.email, '');
      expect(emptyUser.role, '');
      expect(emptyUser.isActive, isFalse);
      expect(emptyUser.studentProfile, isNull);
      expect(emptyUser.teacherProfile, isNull);
    });
  });
}
