<?php

namespace Database\Seeders;

use App\Models\AttendanceRecord;
use App\Models\AuditLog;
use App\Models\Complaint;
use App\Models\ComplaintAttachment;
use App\Models\Enrollment;
use App\Models\SchoolClass;
use App\Models\Session;
use App\Models\Student;
use App\Models\Subject;
use App\Models\Teacher;
use App\Models\TeachingAssignment;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        $currentYear = '2024-2025';

        // 1. DIRECTEUR
        $directorUser = User::create([
            'name' => 'Dr. Ahmed Benali',
            'email' => 'directeur@schoolattendance.test',
            'password' => Hash::make('password'),
            'role' => 'directeur',
            'phone' => '+212 600 000 001',
            'is_active' => true,
        ]);

        // 2. ENSEIGNANTS
        $teacherUser1 = User::create([
            'name' => 'Prof. Jean Martin',
            'email' => 'prof.martin@schoolattendance.test',
            'password' => Hash::make('password'),
            'role' => 'enseignant',
            'phone' => '+212 600 000 002',
            'is_active' => true,
        ]);
        $teacher1 = Teacher::create([
            'user_id' => $teacherUser1->id,
            'teacher_number' => 'ENS2024001',
            'specialty' => 'Architecture Logicielle & API REST',
        ]);

        $teacherUser2 = User::create([
            'name' => 'Prof. Sophie Dupont',
            'email' => 'prof.dupont@schoolattendance.test',
            'password' => Hash::make('password'),
            'role' => 'enseignant',
            'phone' => '+212 600 000 003',
            'is_active' => true,
        ]);
        $teacher2 = Teacher::create([
            'user_id' => $teacherUser2->id,
            'teacher_number' => 'ENS2024002',
            'specialty' => 'Développement Mobile Flutter',
        ]);

        // 3. CLASSES
        $classL3 = SchoolClass::create([
            'name' => 'L3 Informatique',
            'level' => 'Licence 3',
            'academic_year' => $currentYear,
        ]);

        $classM1 = SchoolClass::create([
            'name' => 'M1 Génie Logiciel',
            'level' => 'Master 1',
            'academic_year' => $currentYear,
        ]);

        // 4. MATIÈRES
        $subject1 = Subject::create([
            'code' => 'INFO301',
            'name' => 'Architecture Logicielle & API Laravel',
            'description' => 'Conception API RESTful, Laravel 12, Sanctum, RBAC',
            'coefficient' => 3.00,
        ]);

        $subject2 = Subject::create([
            'code' => 'INFO302',
            'name' => 'Développement Mobile Flutter',
            'description' => 'Widgets, State Management, Consommation API REST',
            'coefficient' => 3.00,
        ]);

        // 5. ÉTUDIANTS (L3 Informatique)
        $studentUser1 = User::create([
            'name' => 'Yasmine Idrissi',
            'email' => 'yasmine@schoolattendance.test',
            'password' => Hash::make('password'),
            'role' => 'etudiant',
            'phone' => '+212 600 000 010',
            'is_active' => true,
        ]);
        $student1 = Student::create([
            'user_id' => $studentUser1->id,
            'student_number' => 'ETU2024001',
            'birth_date' => '2003-04-15',
        ]);
        Enrollment::create([
            'student_id' => $student1->id,
            'class_id' => $classL3->id,
            'academic_year' => $currentYear,
            'status' => 'ACTIF',
        ]);

        $studentUser2 = User::create([
            'name' => 'Karim Mansour',
            'email' => 'karim@schoolattendance.test',
            'password' => Hash::make('password'),
            'role' => 'etudiant',
            'phone' => '+212 600 000 011',
            'is_active' => true,
        ]);
        $student2 = Student::create([
            'user_id' => $studentUser2->id,
            'student_number' => 'ETU2024002',
            'birth_date' => '2002-11-20',
        ]);
        Enrollment::create([
            'student_id' => $student2->id,
            'class_id' => $classL3->id,
            'academic_year' => $currentYear,
            'status' => 'ACTIF',
        ]);

        // 6. AFFECTATIONS D'ENSEIGNEMENT
        $assignment1 = TeachingAssignment::create([
            'teacher_id' => $teacher1->id,
            'subject_id' => $subject1->id,
            'class_id' => $classL3->id,
            'academic_year' => $currentYear,
        ]);

        $assignment2 = TeachingAssignment::create([
            'teacher_id' => $teacher2->id,
            'subject_id' => $subject2->id,
            'class_id' => $classL3->id,
            'academic_year' => $currentYear,
        ]);

        // 7. SÉANCES DE COURS
        $pastSession = Session::create([
            'teaching_assignment_id' => $assignment1->id,
            'session_date' => now()->subDays(2)->format('Y-m-d'),
            'start_time' => '08:30:00',
            'end_time' => '10:30:00',
            'room' => 'Amphi A',
            'status' => 'EFFECTUEE',
        ]);

        $futureSession = Session::create([
            'teaching_assignment_id' => $assignment2->id,
            'session_date' => now()->addDays(1)->format('Y-m-d'),
            'start_time' => '14:00:00',
            'end_time' => '16:00:00',
            'room' => 'Salle TP 3',
            'status' => 'PLANIFIEE',
        ]);

        // 8. FEUILLES D'ÉMARGEMENT / PRÉSENCES (Séance passée)
        $recordKarim = AttendanceRecord::create([
            'session_id' => $pastSession->id,
            'student_id' => $student2->id,
            'status' => 'PRESENT',
            'declared_by_student' => false,
            'justification_status' => 'AUCUN',
            'teacher_confirmed' => true,
            'student_reason' => null,
        ]);

        $recordYasmine = AttendanceRecord::create([
            'session_id' => $pastSession->id,
            'student_id' => $student1->id,
            'status' => 'ABSENT',
            'declared_by_student' => true,
            'justification_status' => 'EN_ATTENTE',
            'teacher_confirmed' => true,
            'student_reason' => 'Rendez-vous médical imprévu',
        ]);

        // 9. RÉCLAMATION & JUSTIFICATIF
        $complaint = Complaint::create([
            'attendance_record_id' => $recordYasmine->id,
            'student_id' => $student1->id,
            'subject' => 'Certificat médical transmis pour absence du cours INFO301',
            'description' => 'Bonjour, je joins mon certificat médical attestant mon incapacité ce matin-là.',
            'status' => 'EN_ATTENTE',
            'teacher_comment' => 'Absence constatée en début de cours, l’étudiante avait prévenu par email.',
            'director_decision' => null,
        ]);

        ComplaintAttachment::create([
            'complaint_id' => $complaint->id,
            'file_path' => 'justifications/certificat_medical_etu001.pdf',
            'original_filename' => 'certificat_medical.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 245760, // 240 KB
        ]);

        // 10. TRACE D'AUDIT INITIALE
        AuditLog::create([
            'user_id' => $directorUser->id,
            'action' => 'SYSTEM_INIT_SEED',
            'entity_type' => 'System',
            'entity_id' => 1,
            'old_values' => null,
            'new_values' => ['message' => 'Base de données initialisée avec les données de démonstration'],
            'ip_address' => '127.0.0.1',
            'user_agent' => 'Console Seeder',
        ]);
    }
}
