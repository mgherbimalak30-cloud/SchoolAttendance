<?php

namespace Tests\Feature;

use App\Models\AttendanceRecord;
use App\Models\Enrollment;
use App\Models\SchoolClass;
use App\Models\Session;
use App\Models\Student;
use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class TeacherAttendancesTest extends TestCase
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
    public function test_attendances_management_requires_authentication(): void
    {
        $this->getJson('/api/teacher/sessions/1/roster')->assertStatus(401);
        $this->postJson('/api/teacher/sessions/1/attendances', [])->assertStatus(401);
        $this->putJson('/api/teacher/attendances/1', [])->assertStatus(401);
    }

    /**
     * 2. Test refus pour étudiant (403)
     */
    public function test_attendances_management_forbidden_for_student(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $this->withToken($studentToken)->getJson('/api/teacher/sessions/1/roster')->assertStatus(403);
        $this->withToken($studentToken)->postJson('/api/teacher/sessions/1/attendances', [])->assertStatus(403);
    }

    /**
     * 3. Test consultation de la feuille d'émargement / roster (200) et isolation (403)
     */
    public function test_teacher_can_fetch_session_roster_and_cannot_view_others(): void
    {
        $martinSession = Session::whereHas('assignment', function ($q) {
            $q->where('teacher_id', 1);
        })->first();

        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)->getJson("/api/teacher/sessions/{$martinSession->id}/roster");

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Feuille d\'émargement de la séance récupérée avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'session' => [
                    'id',
                    'date',
                    'start_time',
                    'end_time',
                    'room',
                    'status',
                    'subject',
                    'class',
                ],
                'summary' => [
                    'total_students',
                    'recorded_count',
                    'presents_count',
                    'absences_count',
                    'lates_count',
                ],
                'roster' => [
                    '*' => [
                        'student' => [
                            'id',
                            'student_number',
                            'name',
                            'email',
                        ],
                        'attendance',
                    ],
                ],
            ]);

        $this->assertEquals(2, $response->json('summary.total_students'));

        // Prof. Dupont tente de consulter le roster de la séance de Prof. Martin (403)
        $this->app['auth']->forgetGuards();
        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');

        $resForbidden = $this->withToken($dupontToken)->getJson("/api/teacher/sessions/{$martinSession->id}/roster");
        $resForbidden->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de cette séance.',
            ]);
    }

    /**
     * 4. Test validation lors de l'enregistrement de l'émargement (422)
     */
    public function test_record_attendances_validation_errors(): void
    {
        $dupontSession = Session::whereHas('assignment', function ($q) {
            $q->where('teacher_id', 2);
        })->first();

        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');

        // Payload vide
        $resEmpty = $this->withToken($dupontToken)->postJson("/api/teacher/sessions/{$dupontSession->id}/attendances", []);
        $resEmpty->assertStatus(422)->assertJsonValidationErrors(['attendances']);

        // Statut invalide
        $resInvalidStatus = $this->withToken($dupontToken)->postJson("/api/teacher/sessions/{$dupontSession->id}/attendances", [
            'attendances' => [
                ['student_id' => 1, 'status' => 'INCONNU'],
            ],
        ]);
        $resInvalidStatus->assertStatus(422)->assertJsonValidationErrors(['attendances.0.status']);
    }

    /**
     * 5. Test refus si l'étudiant n'est pas inscrit dans la classe de la séance (422)
     */
    public function test_cannot_record_attendance_for_student_not_enrolled_in_class(): void
    {
        $dupontSession = Session::whereHas('assignment', function ($q) {
            $q->where('teacher_id', 2);
        })->first();

        // Créer un étudiant externe qui n'est pas dans la classe de la séance
        $externalUser = User::create([
            'name' => 'Étudiant Externe',
            'email' => 'externe@schoolattendance.test',
            'password' => 'password',
            'role' => 'etudiant',
        ]);
        $externalStudent = Student::create([
            'user_id' => $externalUser->id,
            'student_number' => 'ETU9999',
        ]);

        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');

        $response = $this->withToken($dupontToken)->postJson("/api/teacher/sessions/{$dupontSession->id}/attendances", [
            'attendances' => [
                ['student_id' => $externalStudent->id, 'status' => 'PRESENT'],
            ],
        ]);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => "L'étudiant ID {$externalStudent->id} n'est pas inscrit dans la classe de cette séance.",
            ]);
    }

    /**
     * 6. Test enregistrement réussi des présences par l'enseignant (200)
     */
    public function test_teacher_can_successfully_record_session_attendances(): void
    {
        $dupontSession = Session::whereHas('assignment', function ($q) {
            $q->where('teacher_id', 2);
        })->where('status', 'PLANIFIEE')->first();

        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');

        $response = $this->withToken($dupontToken)->postJson("/api/teacher/sessions/{$dupontSession->id}/attendances", [
            'attendances' => [
                ['student_id' => 1, 'status' => 'PRESENT'],
                ['student_id' => 2, 'status' => 'RETARD', 'student_reason' => 'Retard de 15 minutes constaté'],
            ],
        ]);

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Émargement enregistré et validé avec succès par l\'enseignant.',
                'count' => 2,
            ]);

        // Vérifier la base de données
        $this->assertDatabaseHas('attendance_records', [
            'session_id' => $dupontSession->id,
            'student_id' => 1,
            'status' => 'PRESENT',
            'teacher_confirmed' => true,
        ]);

        $this->assertDatabaseHas('attendance_records', [
            'session_id' => $dupontSession->id,
            'student_id' => 2,
            'status' => 'RETARD',
            'teacher_confirmed' => true,
        ]);

        // Vérifier que la séance bascule en EFFECTUEE
        $this->assertEquals('EFFECTUEE', $dupontSession->fresh()->status);

        // Vérifier l'audit log
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'TEACHER_RECORD_ATTENDANCES',
            'entity_type' => 'Session',
            'entity_id' => $dupontSession->id,
        ]);
    }

    /**
     * 7. Test mise à jour individuelle d'un émargement (200) et isolation (403)
     */
    public function test_teacher_can_update_attendance_record_and_cannot_update_others(): void
    {
        // Émargement de Prof. Martin
        $record = AttendanceRecord::whereHas('session.assignment', function ($q) {
            $q->where('teacher_id', 1);
        })->first();

        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)->putJson("/api/teacher/attendances/{$record->id}", [
            'status' => 'RETARD',
            'teacher_confirmed' => true,
            'student_reason' => 'Arrivé avec 20 minutes de retard',
        ]);

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Émargement mis à jour avec succès.',
                'data' => [
                    'id' => $record->id,
                    'status' => 'RETARD',
                    'teacher_confirmed' => true,
                ],
            ]);

        $this->assertEquals('RETARD', $record->fresh()->status);

        // Prof. Dupont tente de modifier cet émargement de Prof. Martin (403)
        $this->app['auth']->forgetGuards();
        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');

        $resForbidden = $this->withToken($dupontToken)->putJson("/api/teacher/attendances/{$record->id}", [
            'status' => 'PRESENT',
        ]);

        $resForbidden->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de cette séance.',
            ]);
    }
}
