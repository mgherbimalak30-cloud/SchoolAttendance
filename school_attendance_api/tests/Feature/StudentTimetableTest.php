<?php

namespace Tests\Feature;

use Tests\TestCase;

class StudentTimetableTest extends TestCase
{
    /**
     * 1. Test accès non authentifié (401)
     */
    public function test_timetable_requires_authentication(): void
    {
        $response = $this->getJson('/api/student/timetable');
        $response->assertStatus(401);
    }

    /**
     * 2. Test accès refusé pour un enseignant ou directeur (403)
     */
    public function test_timetable_forbidden_for_teacher_and_director(): void
    {
        // Enseignant
        $loginTeacher = $this->postJson('/api/auth/login', [
            'email' => 'prof.martin@schoolattendance.test',
            'password' => 'password',
        ]);
        $teacherToken = $loginTeacher->json('data.token');

        $this->withToken($teacherToken)
            ->getJson('/api/student/timetable')
            ->assertStatus(403);

        // Directeur
        $this->app['auth']->forgetGuards();
        $loginDirector = $this->postJson('/api/auth/login', [
            'email' => 'directeur@schoolattendance.test',
            'password' => 'password',
        ]);
        $directorToken = $loginDirector->json('data.token');

        $this->withToken($directorToken)
            ->getJson('/api/student/timetable')
            ->assertStatus(403);
    }

    /**
     * 3. Test récupération de l'emploi du temps pour l'étudiant connecté (200)
     */
    public function test_student_can_fetch_own_class_timetable(): void
    {
        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'yasmine@schoolattendance.test',
            'password' => 'password',
        ]);
        $token = $loginResponse->json('data.token');

        $response = $this->withToken($token)->getJson('/api/student/timetable');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Emploi du temps récupéré avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'count',
                'data' => [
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
                            'coefficient',
                        ],
                        'teacher' => [
                            'id',
                            'name',
                            'specialty',
                        ],
                        'class' => [
                            'id',
                            'name',
                            'level',
                            'academic_year',
                        ],
                    ],
                ],
            ]);

        // Yasmine est en L3 Informatique -> doit récupérer les séances de L3
        $this->assertGreaterThanOrEqual(1, $response->json('count'));
    }

    /**
     * 4. Test filtre par statut de séance (?status=PLANIFIEE)
     */
    public function test_student_can_filter_timetable_by_status(): void
    {
        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'yasmine@schoolattendance.test',
            'password' => 'password',
        ]);
        $token = $loginResponse->json('data.token');

        $response = $this->withToken($token)->getJson('/api/student/timetable?status=PLANIFIEE');

        $response->assertStatus(200);
        foreach ($response->json('data') as $session) {
            $this->assertEquals('PLANIFIEE', $session['status']);
        }
    }
}
