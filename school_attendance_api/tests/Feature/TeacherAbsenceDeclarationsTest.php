<?php

namespace Tests\Feature;

use App\Models\AttendanceRecord;
use App\Models\Session;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class TeacherAbsenceDeclarationsTest extends TestCase
{
    use DatabaseTransactions;

    /**
     * Authentification helper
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
     * 1. Test authentification requise (401)
     */
    public function test_absence_declarations_require_authentication(): void
    {
        $this->getJson('/api/teacher/absence-declarations')->assertStatus(401);
        $this->putJson('/api/teacher/absence-declarations/1/confirm', [])->assertStatus(401);
    }

    /**
     * 2. Test refus pour étudiant (403)
     */
    public function test_absence_declarations_forbidden_for_student(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $this->withToken($studentToken)->getJson('/api/teacher/absence-declarations')->assertStatus(403);
        $this->withToken($studentToken)->putJson('/api/teacher/absence-declarations/1/confirm', [])->assertStatus(403);
    }

    /**
     * 3. Test consultation des déclarations d'absence pour ses cours (200)
     */
    public function test_teacher_can_fetch_absence_declarations(): void
    {
        // Yasmine a une déclaration d'absence dans la séance de Prof. Martin
        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)->getJson('/api/teacher/absence-declarations');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Déclarations d\'absence récupérées avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'count',
                'data' => [
                    '*' => [
                        'id',
                        'status',
                        'declared_by_student',
                        'student_reason',
                        'teacher_confirmed',
                        'session',
                    ],
                ],
            ]);

        $this->assertGreaterThanOrEqual(1, $response->json('count'));
        $this->assertTrue($response->json('data.0.declared_by_student'));
    }

    /**
     * 4. Test confirmation / validation d'une déclaration d'absence (200)
     */
    public function test_teacher_can_confirm_absence_declaration(): void
    {
        // Récupérer la déclaration d'absence de Yasmine pour le cours de Prof. Martin
        $declaration = AttendanceRecord::whereHas('session.assignment', function ($q) {
            $q->where('teacher_id', 1);
        })->where('declared_by_student', true)->first();

        $declaration->update(['teacher_confirmed' => false]);

        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)->putJson("/api/teacher/absence-declarations/{$declaration->id}/confirm", [
            'status' => 'ABSENT',
            'teacher_confirmed' => true,
            'teacher_comment' => 'Absence constatée et justifiée en amont par email',
        ]);

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Déclaration d\'absence traitée et confirmée avec succès.',
                'data' => [
                    'id' => $declaration->id,
                    'status' => 'ABSENT',
                    'teacher_confirmed' => true,
                ],
            ]);

        $this->assertTrue($declaration->fresh()->teacher_confirmed);

        // Vérifier l'audit log
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'TEACHER_CONFIRM_ABSENCE_DECLARATION',
            'entity_type' => 'AttendanceRecord',
            'entity_id' => $declaration->id,
        ]);
    }

    /**
     * 5. Test isolation : Prof. Dupont ne peut pas confirmer une déclaration du cours de Prof. Martin (403)
     */
    public function test_teacher_cannot_confirm_other_teachers_absence_declaration(): void
    {
        $declaration = AttendanceRecord::whereHas('session.assignment', function ($q) {
            $q->where('teacher_id', 1);
        })->where('declared_by_student', true)->first();

        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');

        $response = $this->withToken($dupontToken)->putJson("/api/teacher/absence-declarations/{$declaration->id}/confirm", [
            'teacher_confirmed' => true,
        ]);

        $response->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de cette séance.',
            ]);
    }

    /**
     * 6. Test refus de confirmation sur un émargement non déclaré par l'étudiant (422)
     */
    public function test_cannot_confirm_record_not_declared_by_student(): void
    {
        // Karim a une présence non déclarée par l'étudiant (declared_by_student = false)
        $record = AttendanceRecord::whereHas('session.assignment', function ($q) {
            $q->where('teacher_id', 1);
        })->where('declared_by_student', false)->first();

        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)->putJson("/api/teacher/absence-declarations/{$record->id}/confirm", [
            'teacher_confirmed' => true,
        ]);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Cet émargement n\'est pas une déclaration d\'absence soumise par un étudiant.',
            ]);
    }
}
