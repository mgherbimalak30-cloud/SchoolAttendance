<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class StudentDashboardTest extends TestCase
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
     * 1. Test authentification requise (401)
     */
    public function test_dashboard_requires_authentication(): void
    {
        $response = $this->getJson('/api/student/dashboard');
        $response->assertStatus(401);
    }

    /**
     * 2. Test accès refusé pour enseignant et directeur (403)
     */
    public function test_dashboard_forbidden_for_teacher_and_director(): void
    {
        $teacherToken = $this->authenticateAs('prof.martin@schoolattendance.test');
        $this->withToken($teacherToken)->getJson('/api/student/dashboard')->assertStatus(403);

        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $this->withToken($directorToken)->getJson('/api/student/dashboard')->assertStatus(403);
    }

    /**
     * 3. Test récupération du tableau de bord étudiant complet (200)
     */
    public function test_student_can_fetch_complete_dashboard(): void
    {
        $yasmineToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $response = $this->withToken($yasmineToken)->getJson('/api/student/dashboard');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Tableau de bord étudiant récupéré avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'student' => [
                        'id',
                        'student_number',
                        'name',
                        'email',
                        'classes' => [
                            '*' => [
                                'id',
                                'name',
                                'level',
                                'academic_year',
                            ],
                        ],
                    ],
                    'summary' => [
                        'total_records',
                        'attendance_rate',
                        'presents',
                        'absences',
                        'lates',
                        'justified_absences',
                        'pending_justifications',
                        'unjustified_absences',
                        'pending_complaints',
                    ],
                    'upcoming_sessions' => [
                        '*' => [
                            'id',
                            'date',
                            'start_time',
                            'end_time',
                            'room',
                            'status',
                            'subject' => [
                                'id',
                                'code',
                                'name',
                            ],
                            'teacher' => [
                                'id',
                                'name',
                            ],
                        ],
                    ],
                ],
            ]);

        // Yasmine est dans le seeder : 1 absence, 1 réclamation en attente
        $this->assertEquals('Yasmine Idrissi', $response->json('data.student.name'));
        $this->assertEquals(1, $response->json('data.summary.absences'));
        $this->assertEquals(1, $response->json('data.summary.pending_justifications'));
        $this->assertEquals(1, $response->json('data.summary.pending_complaints'));
    }
}
