<?php

namespace Tests\Feature;

use App\Models\SchoolClass;
use App\Models\Student;
use App\Models\Teacher;
use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class DirectorUserManagementTest extends TestCase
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
    public function test_user_management_requires_authentication(): void
    {
        $this->getJson('/api/director/students')->assertStatus(401);
        $this->postJson('/api/director/students', [])->assertStatus(401);
        $this->getJson('/api/director/teachers')->assertStatus(401);
        $this->postJson('/api/director/teachers', [])->assertStatus(401);
    }

    /**
     * 2. Test refus pour étudiant et enseignant (403)
     */
    public function test_user_management_forbidden_for_student_and_teacher(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');
        $this->withToken($studentToken)->getJson('/api/director/students')->assertStatus(403);
        $this->withToken($studentToken)->getJson('/api/director/teachers')->assertStatus(403);

        $this->app['auth']->forgetGuards();
        $teacherToken = $this->authenticateAs('prof.martin@schoolattendance.test');
        $this->withToken($teacherToken)->postJson('/api/director/students', [])->assertStatus(403);
    }

    /**
     * 3. Test listing des étudiants avec recherche et filtre (200)
     */
    public function test_director_can_list_and_search_students(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        // Listing global
        $response = $this->withToken($directorToken)->getJson('/api/director/students');
        $response->assertStatus(200);
        $this->assertGreaterThanOrEqual(2, $response->json('count'));

        // Recherche par mot-clé (Yasmine)
        $resSearch = $this->withToken($directorToken)->getJson('/api/director/students?search=Yasmine');
        $resSearch->assertStatus(200);
        $this->assertEquals(1, $resSearch->json('count'));
        $this->assertEquals('Yasmine Idrissi', $resSearch->json('data.0.name'));
    }

    /**
     * 4. Test création d'un étudiant avec compte et inscription en classe (201)
     */
    public function test_director_can_create_student_with_enrollment(): void
    {
        $class = SchoolClass::first();
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $payload = [
            'name' => 'Nouvel Étudiant Test',
            'email' => 'nouvel.etudiant@schoolattendance.test',
            'password' => 'secret123',
            'phone' => '+212 611 223 344',
            'student_number' => 'ETU2025999',
            'birth_date' => '2004-06-10',
            'class_id' => $class->id,
            'academic_year' => '2024-2025',
        ];

        $response = $this->withToken($directorToken)->postJson('/api/director/students', $payload);

        $response->assertStatus(201)
            ->assertJson([
                'success' => true,
                'message' => 'Étudiant créé avec succès.',
                'data' => [
                    'student_number' => 'ETU2025999',
                    'user' => [
                        'name' => 'Nouvel Étudiant Test',
                        'email' => 'nouvel.etudiant@schoolattendance.test',
                        'role' => 'etudiant',
                    ],
                ],
            ]);

        // Vérifier en base
        $this->assertDatabaseHas('users', ['email' => 'nouvel.etudiant@schoolattendance.test', 'role' => 'etudiant']);
        $this->assertDatabaseHas('students', ['student_number' => 'ETU2025999']);
        $this->assertDatabaseHas('enrollments', ['class_id' => $class->id, 'status' => 'ACTIF']);

        // Vérifier l'audit log
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'DIRECTOR_CREATE_STUDENT',
            'entity_type' => 'Student',
        ]);
    }

    /**
     * 5. Test modification d'un étudiant (200)
     */
    public function test_director_can_update_student(): void
    {
        $student = Student::first();
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($directorToken)->putJson("/api/director/students/{$student->id}", [
            'name' => 'Nom Modifié par Direction',
            'phone' => '+212 699 887 766',
        ]);

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Étudiant mis à jour avec succès.',
            ]);

        $this->assertEquals('Nom Modifié par Direction', $student->user->fresh()->name);
    }

    /**
     * 6. Test basculement de statut actif/désactivé d'un étudiant (200)
     */
    public function test_director_can_toggle_student_status(): void
    {
        $student = Student::first();
        $initialStatus = $student->user->is_active;

        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($directorToken)->patchJson("/api/director/students/{$student->id}/toggle-status");

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'data' => [
                    'id' => $student->id,
                    'is_active' => ! $initialStatus,
                ],
            ]);

        $this->assertEquals(! $initialStatus, $student->user->fresh()->is_active);
    }

    /**
     * 7. Test listing des enseignants et consultation du profil (200)
     */
    public function test_director_can_list_and_view_teachers(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($directorToken)->getJson('/api/director/teachers');
        $response->assertStatus(200);
        $this->assertGreaterThanOrEqual(2, $response->json('count'));

        $teacher = Teacher::first();
        $resShow = $this->withToken($directorToken)->getJson("/api/director/teachers/{$teacher->id}");
        $resShow->assertStatus(200)
            ->assertJson([
                'success' => true,
                'data' => [
                    'id' => $teacher->id,
                    'teacher_number' => $teacher->teacher_number,
                ],
            ]);
    }

    /**
     * 8. Test création et mise à jour d'un enseignant (201 & 200)
     */
    public function test_director_can_create_and_update_teacher(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        // Création
        $resCreate = $this->withToken($directorToken)->postJson('/api/director/teachers', [
            'name' => 'Prof. Nouveau Recruté',
            'email' => 'prof.nouveau@schoolattendance.test',
            'password' => 'secret123',
            'teacher_number' => 'ENS2025099',
            'specialty' => 'DevOps & Cloud Computing',
        ]);

        $resCreate->assertStatus(201)
            ->assertJson([
                'success' => true,
                'data' => [
                    'teacher_number' => 'ENS2025099',
                    'specialty' => 'DevOps & Cloud Computing',
                ],
            ]);

        $teacherId = $resCreate->json('data.id');

        // Mise à jour
        $resUpdate = $this->withToken($directorToken)->putJson("/api/director/teachers/{$teacherId}", [
            'specialty' => 'DevOps, CI/CD & Kubernetes',
        ]);

        $resUpdate->assertStatus(200);
        $this->assertEquals('DevOps, CI/CD & Kubernetes', Teacher::find($teacherId)->specialty);

        // Désactivation
        $resToggle = $this->withToken($directorToken)->patchJson("/api/director/teachers/{$teacherId}/toggle-status");
        $resToggle->assertStatus(200);
        $this->assertFalse(Teacher::find($teacherId)->user->is_active);
    }
}
