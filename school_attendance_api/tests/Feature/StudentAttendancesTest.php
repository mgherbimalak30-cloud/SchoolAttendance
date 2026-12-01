<?php

namespace Tests\Feature;

use Tests\TestCase;

class StudentAttendancesTest extends TestCase
{
    /**
     * 1. Test accès non authentifié (401)
     */
    public function test_attendances_requires_authentication(): void
    {
        $response = $this->getJson('/api/student/attendances');
        $response->assertStatus(401);
    }

    /**
     * 2. Test accès refusé pour un enseignant ou directeur (403)
     */
    public function test_attendances_forbidden_for_teacher_and_director(): void
    {
        $loginTeacher = $this->postJson('/api/auth/login', [
            'email' => 'prof.martin@schoolattendance.test',
            'password' => 'password',
        ]);
        $teacherToken = $loginTeacher->json('data.token');

        $this->withToken($teacherToken)
            ->getJson('/api/student/attendances')
            ->assertStatus(403);
    }

    /**
     * 3. Test récupération de l'historique et du bilan d'assiduité personnel de l'étudiant
     */
    public function test_student_can_fetch_own_attendance_history_and_summary(): void
    {
        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'yasmine@schoolattendance.test',
            'password' => 'password',
        ]);
        $token = $loginResponse->json('data.token');

        $response = $this->withToken($token)->getJson('/api/student/attendances');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Historique des présences récupéré avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'summary' => [
                    'total_records',
                    'presents',
                    'absences',
                    'lates',
                    'justified_absences',
                    'pending_justifications',
                    'attendance_rate',
                ],
                'count',
                'data' => [
                    '*' => [
                        'id',
                        'status',
                        'declared_by_student',
                        'justification_status',
                        'teacher_confirmed',
                        'student_reason',
                        'session' => [
                            'id',
                            'date',
                            'start_time',
                            'end_time',
                            'room',
                            'subject' => [
                                'id',
                                'code',
                                'name',
                                'coefficient',
                            ],
                            'teacher' => [
                                'id',
                                'name',
                            ],
                        ],
                    ],
                ],
            ]);

        // Yasmine a 1 absence dans le seeder
        $this->assertEquals(1, $response->json('count'));
        $this->assertEquals('ABSENT', $response->json('data.0.status'));
        $this->assertEquals('EN_ATTENTE', $response->json('data.0.justification_status'));
    }

    /**
     * 4. Test isolation stricte : Karim ne voit QUE ses propres présences
     */
    public function test_student_cannot_see_other_students_records(): void
    {
        $loginKarim = $this->postJson('/api/auth/login', [
            'email' => 'karim@schoolattendance.test',
            'password' => 'password',
        ]);
        $karimToken = $loginKarim->json('data.token');

        $response = $this->withToken($karimToken)->getJson('/api/student/attendances');

        $response->assertStatus(200);
        // Karim a 1 présence dans le seeder (pas d'absence)
        $this->assertEquals(1, $response->json('count'));
        $this->assertEquals('PRESENT', $response->json('data.0.status'));
        $this->assertEquals(100.0, $response->json('summary.attendance_rate'));
    }

    /**
     * 5. Test filtrage par statut (?status=ABSENT)
     */
    public function test_filter_by_status(): void
    {
        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'yasmine@schoolattendance.test',
            'password' => 'password',
        ]);
        $token = $loginResponse->json('data.token');

        // Filtrer par ABSENT (doit retourner 1)
        $resAbsent = $this->withToken($token)->getJson('/api/student/attendances?status=ABSENT');
        $resAbsent->assertStatus(200);
        $this->assertEquals(1, $resAbsent->json('count'));

        // Filtrer par PRESENT pour Yasmine (doit retourner 0 car elle n'a qu'une absence)
        $resPresent = $this->withToken($token)->getJson('/api/student/attendances?status=PRESENT');
        $resPresent->assertStatus(200);
        $this->assertEquals(0, $resPresent->json('count'));
    }

    /**
     * 6. Test filtrage par matière (?subject_id=1)
     */
    public function test_filter_by_subject(): void
    {
        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'yasmine@schoolattendance.test',
            'password' => 'password',
        ]);
        $token = $loginResponse->json('data.token');

        $response = $this->withToken($token)->getJson('/api/student/attendances?subject_id=1');
        $response->assertStatus(200);
        $this->assertEquals(1, $response->json('count'));
        $this->assertEquals('INFO301', $response->json('data.0.session.subject.code'));
    }
}
