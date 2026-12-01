<?php

namespace Tests\Feature;

use App\Models\SchoolClass;
use App\Models\Session;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class TeacherCoursesAndSessionsTest extends TestCase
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
    public function test_courses_and_sessions_require_authentication(): void
    {
        $this->getJson('/api/teacher/courses')->assertStatus(401);
        $this->getJson('/api/teacher/sessions')->assertStatus(401);
        $this->getJson('/api/teacher/sessions/1')->assertStatus(401);
        $this->getJson('/api/teacher/classes/1/students')->assertStatus(401);
        $this->getJson('/api/teacher/timetable')->assertStatus(401);
    }

    /**
     * 2. Test refus pour étudiant (403)
     */
    public function test_courses_and_sessions_forbidden_for_student(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $this->withToken($studentToken)->getJson('/api/teacher/courses')->assertStatus(403);
        $this->withToken($studentToken)->getJson('/api/teacher/sessions')->assertStatus(403);
    }

    /**
     * 3. Test consultation des cours affectés à l'enseignant (200)
     */
    public function test_teacher_can_fetch_assigned_courses(): void
    {
        $teacherToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($teacherToken)->getJson('/api/teacher/courses');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Affectations d\'enseignement récupérées avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'count',
                'data' => [
                    '*' => [
                        'id',
                        'academic_year',
                        'subject' => [
                            'id',
                            'code',
                            'name',
                            'coefficient',
                        ],
                        'class' => [
                            'id',
                            'name',
                            'level',
                            'students_count',
                        ],
                        'sessions_count',
                    ],
                ],
            ]);

        $this->assertGreaterThanOrEqual(1, $response->json('count'));
        $this->assertEquals('INFO301', $response->json('data.0.subject.code'));
    }

    /**
     * 4. Test consultation des séances et filtrage (200)
     */
    public function test_teacher_can_fetch_sessions_with_filters(): void
    {
        $teacherToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        // Liste globale
        $response = $this->withToken($teacherToken)->getJson('/api/teacher/sessions');
        $response->assertStatus(200);
        $this->assertGreaterThanOrEqual(1, $response->json('count'));

        // Filtre par statut EFFECTUEE
        $resCompleted = $this->withToken($teacherToken)->getJson('/api/teacher/sessions?status=EFFECTUEE');
        $resCompleted->assertStatus(200);
        foreach ($resCompleted->json('data') as $item) {
            $this->assertEquals('EFFECTUEE', $item['status']);
        }
    }

    /**
     * 5. Test consultation du détail d'une séance (200) et isolation stricte (403)
     */
    public function test_teacher_can_view_own_session_detail_and_cannot_view_others(): void
    {
        // Session 1 appartient à Prof. Martin (INFO301)
        $martinSession = Session::whereHas('assignment', function ($q) {
            $q->where('teacher_id', 1);
        })->first();

        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)->getJson("/api/teacher/sessions/{$martinSession->id}");
        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'data' => [
                    'session' => [
                        'id' => $martinSession->id,
                    ],
                ],
            ])
            ->assertJsonStructure([
                'success',
                'data' => [
                    'session',
                    'metrics' => [
                        'class_students_count',
                        'recorded_attendances_count',
                        'presents_count',
                        'absences_count',
                        'lates_count',
                        'is_completed',
                    ],
                ],
            ]);

        // Prof. Dupont (teacher_id = 2) tente de consulter la séance de Prof. Martin (403)
        $this->app['auth']->forgetGuards();
        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');

        $resForbidden = $this->withToken($dupontToken)->getJson("/api/teacher/sessions/{$martinSession->id}");
        $resForbidden->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de cette séance.',
            ]);
    }

    /**
     * 6. Test consultation de la liste des étudiants d'une classe (200) et isolation (403)
     */
    public function test_teacher_can_fetch_class_students_and_cannot_view_unassigned_class(): void
    {
        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        // Classe 1 (L3 Informatique) où Prof. Martin enseigne
        $response = $this->withToken($martinToken)->getJson('/api/teacher/classes/1/students');
        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Liste des étudiants de la classe récupérée avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'class' => [
                    'id',
                    'name',
                    'level',
                ],
                'count',
                'data' => [
                    '*' => [
                        'id',
                        'student_number',
                        'name',
                        'email',
                    ],
                ],
            ]);

        $this->assertEquals(2, $response->json('count')); // Yasmine et Karim

        // Créer une classe externe sans affectation pour Prof. Martin
        $externalClass = SchoolClass::create([
            'name' => 'Master Spécialisé Cybersécurité',
            'level' => 'M2',
            'academic_year' => '2024-2025',
        ]);

        $resForbidden = $this->withToken($martinToken)->getJson("/api/teacher/classes/{$externalClass->id}/students");
        $resForbidden->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'enseignez dans aucune matière pour cette classe.',
            ]);
    }

    /**
     * 7. Test emploi du temps enseignant (200)
     */
    public function test_teacher_can_fetch_timetable(): void
    {
        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)->getJson('/api/teacher/timetable');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Emploi du temps enseignant récupéré avec succès.',
            ]);

        $this->assertGreaterThanOrEqual(1, $response->json('count'));
    }
}
