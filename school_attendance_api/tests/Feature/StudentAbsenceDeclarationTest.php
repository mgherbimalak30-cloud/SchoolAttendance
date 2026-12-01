<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\SchoolClass;
use App\Models\Session;
use App\Models\Subject;
use App\Models\Teacher;
use App\Models\TeachingAssignment;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class StudentAbsenceDeclarationTest extends TestCase
{
    use DatabaseTransactions;

    /**
     * Obtenir un token pour un utilisateur donné.
     */
    private function authenticateAs(string $email): string
    {
        $response = $this->postJson('/api/auth/login', [
            'email' => $email,
            'password' => 'password',
        ]);

        return $response->json('data.token');
    }

    /**
     * 1. Test accès non authentifié (401)
     */
    public function test_absence_declaration_requires_authentication(): void
    {
        $response = $this->postJson('/api/student/absences/declare', [
            'session_id' => 1,
            'reason' => 'Motif d\'absence pour test',
        ]);

        $response->assertStatus(401);
    }

    /**
     * 2. Test accès refusé pour un enseignant ou directeur (403)
     */
    public function test_absence_declaration_forbidden_for_teacher_and_director(): void
    {
        $teacherToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $this->withToken($teacherToken)
            ->postJson('/api/student/absences/declare', [
                'session_id' => 1,
                'reason' => 'Motif d\'absence pour test',
            ])
            ->assertStatus(403);

        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $this->withToken($directorToken)
            ->postJson('/api/student/absences/declare', [
                'session_id' => 1,
                'reason' => 'Motif d\'absence pour test',
            ])
            ->assertStatus(403);
    }

    /**
     * 3. Test validations des champs (422)
     */
    public function test_absence_declaration_validations(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        // Champs manquants
        $response = $this->withToken($studentToken)->postJson('/api/student/absences/declare', []);
        $response->assertStatus(422)
            ->assertJsonValidationErrors(['session_id', 'reason']);

        // Séance inexistante
        $response = $this->withToken($studentToken)->postJson('/api/student/absences/declare', [
            'session_id' => 99999,
            'reason' => 'Motif valide pour le test',
        ]);
        $response->assertStatus(422)
            ->assertJsonValidationErrors(['session_id']);

        // Motif trop court (< 5 caractères)
        $response = $this->withToken($studentToken)->postJson('/api/student/absences/declare', [
            'session_id' => 1,
            'reason' => 'abc',
        ]);
        $response->assertStatus(422)
            ->assertJsonValidationErrors(['reason']);
    }

    /**
     * 4. Test refus si l'étudiant n'est pas inscrit dans la classe de la séance (403)
     */
    public function test_absence_declaration_rejected_if_student_not_enrolled_in_class(): void
    {
        // Créer une classe M2 avec une séance sans y inscrire Yasmine
        $classM2 = SchoolClass::create([
            'name' => 'M2 Informatique Spéciale',
            'level' => 'Master 2',
            'academic_year' => '2024-2025',
        ]);

        $subject = Subject::first();
        $teacher = Teacher::first();

        $assignment = TeachingAssignment::create([
            'teacher_id' => $teacher->id,
            'subject_id' => $subject->id,
            'class_id' => $classM2->id,
            'academic_year' => '2024-2025',
        ]);

        $otherSession = Session::create([
            'teaching_assignment_id' => $assignment->id,
            'session_date' => now()->addDays(3)->format('Y-m-d'),
            'start_time' => '10:00:00',
            'end_time' => '12:00:00',
            'room' => 'Labo 1',
            'status' => 'PLANIFIEE',
        ]);

        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $response = $this->withToken($studentToken)->postJson('/api/student/absences/declare', [
            'session_id' => $otherSession->id,
            'reason' => 'Je ne pourrai pas assister au cours',
        ]);

        $response->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas inscrit dans la classe associée à cette séance.',
            ]);
    }

    /**
     * 5. Test refus si la séance est annulée (422)
     */
    public function test_absence_declaration_rejected_for_cancelled_session(): void
    {
        $session = Session::first();
        $session->update(['status' => 'ANNULEE']);

        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $response = $this->withToken($studentToken)->postJson('/api/student/absences/declare', [
            'session_id' => $session->id,
            'reason' => 'Motif d\'absence pour test',
        ]);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Impossible de déclarer une absence pour une séance annulée.',
            ]);
    }

    /**
     * 6. Test déclaration d'absence réussie pour une séance future (201)
     */
    public function test_student_can_successfully_declare_absence(): void
    {
        // Trouver la séance future où Yasmine n'a pas encore d'émargement
        $futureSession = Session::where('status', 'PLANIFIEE')->first();

        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $response = $this->withToken($studentToken)->postJson('/api/student/absences/declare', [
            'session_id' => $futureSession->id,
            'reason' => 'Rendez-vous consulaire pour renouvellement de passeport',
        ]);

        $response->assertStatus(201)
            ->assertJson([
                'success' => true,
                'message' => 'Déclaration d\'absence enregistrée avec succès.',
                'data' => [
                    'status' => 'ABSENT',
                    'declared_by_student' => true,
                    'justification_status' => 'EN_ATTENTE',
                    'teacher_confirmed' => false,
                    'student_reason' => 'Rendez-vous consulaire pour renouvellement de passeport',
                ],
            ]);

        // Vérifier l'enregistrement d'audit
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'STUDENT_DECLARE_ABSENCE',
            'entity_type' => 'AttendanceRecord',
        ]);
    }

    /**
     * 7. Test refus en cas de double déclaration pour la même séance (422)
     */
    public function test_cannot_declare_absence_twice_for_same_session(): void
    {
        $futureSession = Session::where('status', 'PLANIFIEE')->first();
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        // Première déclaration
        $this->withToken($studentToken)->postJson('/api/student/absences/declare', [
            'session_id' => $futureSession->id,
            'reason' => 'Première déclaration de motif',
        ])->assertStatus(201);

        // Seconde déclaration identique
        $response = $this->withToken($studentToken)->postJson('/api/student/absences/declare', [
            'session_id' => $futureSession->id,
            'reason' => 'Tentative de déclaration répétée',
        ]);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Vous avez déjà déclaré une absence pour cette séance.',
            ]);
    }

    /**
     * 8. Test refus si l'émargement a déjà été confirmé par l'enseignant (422)
     */
    public function test_cannot_declare_absence_if_already_teacher_confirmed(): void
    {
        // Karim a une présence validée (teacher_confirmed = true) dans pastSession
        $pastSession = Session::where('status', 'EFFECTUEE')->first();
        $karimToken = $this->authenticateAs('karim@schoolattendance.test');

        $response = $this->withToken($karimToken)->postJson('/api/student/absences/declare', [
            'session_id' => $pastSession->id,
            'reason' => 'Déclaration a posteriori non permise',
        ]);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'L\'émargement de cette séance a déjà été validé par l\'enseignant. Veuillez soumettre une réclamation si nécessaire.',
            ]);
    }
}
