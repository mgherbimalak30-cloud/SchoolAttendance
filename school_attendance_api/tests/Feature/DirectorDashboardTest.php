<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class DirectorDashboardTest extends TestCase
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
    public function test_director_dashboard_requires_authentication(): void
    {
        $this->getJson('/api/director/dashboard')->assertStatus(401);
    }

    /**
     * 2. Test refus pour étudiant et enseignant (403)
     */
    public function test_director_dashboard_forbidden_for_student_and_teacher(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');
        $this->withToken($studentToken)->getJson('/api/director/dashboard')->assertStatus(403);

        $this->app['auth']->forgetGuards();
        $teacherToken = $this->authenticateAs('prof.martin@schoolattendance.test');
        $this->withToken($teacherToken)->getJson('/api/director/dashboard')->assertStatus(403);
    }

    /**
     * 3. Test consultation réussie du tableau de bord de direction (200)
     */
    public function test_director_can_fetch_global_dashboard_and_breakdown_stats(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($directorToken)->getJson('/api/director/dashboard');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Tableau de bord de direction récupéré avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'kpis' => [
                        'total_students',
                        'total_teachers',
                        'total_classes',
                        'total_subjects',
                        'total_assignments',
                        'total_sessions',
                        'completed_sessions',
                        'planned_sessions',
                        'cancelled_sessions',
                    ],
                    'attendance' => [
                        'total_records',
                        'global_attendance_rate',
                        'presents',
                        'absences',
                        'lates',
                        'justified_absences',
                        'pending_justifications',
                    ],
                    'complaints' => [
                        'total',
                        'pending',
                        'accepted',
                        'refused',
                    ],
                    'stats_by_class' => [
                        '*' => [
                            'id',
                            'name',
                            'level',
                            'academic_year',
                            'students_count',
                            'sessions_count',
                            'total_records',
                            'presents',
                            'absences',
                            'lates',
                            'attendance_rate',
                        ],
                    ],
                    'stats_by_subject' => [
                        '*' => [
                            'id',
                            'code',
                            'name',
                            'coefficient',
                            'sessions_count',
                            'total_records',
                            'presents',
                            'absences',
                            'lates',
                            'attendance_rate',
                        ],
                    ],
                ],
            ]);

        // Données du seeder initial
        $this->assertGreaterThanOrEqual(2, $response->json('data.kpis.total_students'));
        $this->assertGreaterThanOrEqual(2, $response->json('data.kpis.total_teachers'));
        $this->assertGreaterThanOrEqual(2, $response->json('data.kpis.total_classes'));
        $this->assertGreaterThanOrEqual(2, $response->json('data.kpis.total_subjects'));
        $this->assertGreaterThanOrEqual(1, $response->json('data.attendance.total_records'));
    }
}
