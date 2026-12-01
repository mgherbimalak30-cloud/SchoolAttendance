<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class TeacherDashboardTest extends TestCase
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
    public function test_teacher_dashboard_requires_authentication(): void
    {
        $response = $this->getJson('/api/teacher/dashboard');
        $response->assertStatus(401);
    }

    /**
     * 2. Test refus pour étudiant et directeur (403)
     */
    public function test_teacher_dashboard_forbidden_for_student_and_director(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');
        $this->withToken($studentToken)->getJson('/api/teacher/dashboard')->assertStatus(403);

        $this->app['auth']->forgetGuards();
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $this->withToken($directorToken)->getJson('/api/teacher/dashboard')->assertStatus(403);
    }

    /**
     * 3. Test consultation réussie du dashboard enseignant (200)
     */
    public function test_teacher_can_fetch_dashboard_metrics_and_today_sessions(): void
    {
        $teacherToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($teacherToken)->getJson('/api/teacher/dashboard');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Tableau de bord enseignant récupéré avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'teacher' => [
                        'id',
                        'teacher_number',
                        'name',
                        'email',
                        'specialty',
                    ],
                    'summary' => [
                        'today_sessions_count',
                        'total_students',
                        'total_absences',
                        'total_presents',
                        'total_lates',
                        'pending_absence_declarations',
                        'pending_complaints',
                    ],
                    'today_sessions',
                ],
            ]);

        // Vérifications pour Prof. Martin
        $this->assertEquals('Prof. Jean Martin', $response->json('data.teacher.name'));
        $this->assertEquals('ENS2024001', $response->json('data.teacher.teacher_number'));
        $this->assertGreaterThanOrEqual(1, $response->json('data.summary.total_students'));
        $this->assertGreaterThanOrEqual(1, $response->json('data.summary.total_absences'));
        $this->assertGreaterThanOrEqual(1, $response->json('data.summary.pending_complaints'));
    }
}
