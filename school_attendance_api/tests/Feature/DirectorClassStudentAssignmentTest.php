<?php

namespace Tests\Feature;

use App\Models\Enrollment;
use App\Models\SchoolClass;
use App\Models\Student;
use App\Models\Subject;
use App\Models\Teacher;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class DirectorClassStudentAssignmentTest extends TestCase
{
    use DatabaseTransactions;

    private function authenticateAs(string $email): string
    {
        $this->app['auth']->forgetGuards();
        $response = $this->postJson('/api/auth/login', [
            'email' => $email,
            'password' => 'password',
        ]);

        return $response->json('data.token');
    }

    /**
     * Scénario complet des 10 exigences obligatoires :
     * Création classe/étudiants, affectation simple & multiple, consultation,
     * recherche non affectés, transfert, prévention doublons, actualisation effectif,
     * synchronisation Enseignant et refus 403 pour enseignant non affecté.
     */
    public function test_full_class_and_student_assignment_lifecycle_with_teacher_sync(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        // 1. Création de deux classes (L1 Informatique & L2 Informatique)
        $resClass1 = $this->withToken($directorToken)->postJson('/api/director/classes', [
            'name' => 'L1 Informatique Test',
            'level' => 'Licence 1',
            'academic_year' => '2025-2026',
        ]);
        $resClass1->assertStatus(201);
        $class1Id = $resClass1->json('data.id');

        $resClass2 = $this->withToken($directorToken)->postJson('/api/director/classes', [
            'name' => 'L2 Informatique Test',
            'level' => 'Licence 2',
            'academic_year' => '2025-2026',
        ]);
        $resClass2->assertStatus(201);
        $class2Id = $resClass2->json('data.id');

        // 2. Création de 3 nouveaux étudiants sans classe initiale
        $student1Id = $this->withToken($directorToken)->postJson('/api/director/students', [
            'name' => 'Amine Ben Salah',
            'email' => 'amine.test@schoolattendance.test',
            'password' => 'password123',
            'student_number' => 'ETU-TEST-001',
        ])->assertStatus(201)->json('data.id');

        $student2Id = $this->withToken($directorToken)->postJson('/api/director/students', [
            'name' => 'Sarra Trabelsi',
            'email' => 'sarra.test@schoolattendance.test',
            'password' => 'password123',
            'student_number' => 'ETU-TEST-002',
        ])->assertStatus(201)->json('data.id');

        $student3Id = $this->withToken($directorToken)->postJson('/api/director/students', [
            'name' => 'Youssef Gharbi',
            'email' => 'youssef.test@schoolattendance.test',
            'password' => 'password123',
            'student_number' => 'ETU-TEST-003',
        ])->assertStatus(201)->json('data.id');

        // 6. Recherche d'étudiants non affectés (avant affectation)
        $resUnassignedSearch = $this->withToken($directorToken)
            ->getJson('/api/director/students/unassigned?only_without_class=1&search=ETU-TEST-00');
        $resUnassignedSearch->assertStatus(200);
        $unassignedIds = collect($resUnassignedSearch->json('data'))->pluck('id')->all();
        $this->assertContains($student1Id, $unassignedIds);
        $this->assertContains($student2Id, $unassignedIds);
        $this->assertContains($student3Id, $unassignedIds);

        // 3. Affectation d'un seul étudiant à L1 Informatique
        $resSingleAssign = $this->withToken($directorToken)->postJson("/api/director/classes/{$class1Id}/students", [
            'student_ids' => [$student1Id],
        ]);
        $resSingleAssign->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.assigned_count', 1)
            ->assertJsonPath('data.active_students_count', 1);

        // 4 & 8. Affectation multiple à L1 Informatique incluant un doublon volontaire ($student1Id déjà inscrit)
        $resBulkAssign = $this->withToken($directorToken)->postJson("/api/director/classes/{$class1Id}/students", [
            'student_ids' => [$student1Id, $student2Id, $student3Id, $student2Id],
        ]);
        $resBulkAssign->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.assigned_count', 2)
            ->assertJsonPath('data.already_enrolled_count', 1)
            ->assertJsonPath('data.active_students_count', 3);

        // Vérifier en base MySQL qu'il n'y a aucun doublon dans enrollments
        $this->assertEquals(
            3,
            Enrollment::where('class_id', $class1Id)->where('status', 'ACTIF')->count()
        );
        $this->assertEquals(
            1,
            Enrollment::where('class_id', $class1Id)->where('student_id', $student1Id)->count()
        );

        // 5. Consultation des étudiants de la classe L1
        $resClassStudents = $this->withToken($directorToken)->getJson("/api/director/classes/{$class1Id}/students");
        $resClassStudents->assertStatus(200)
            ->assertJsonPath('count', 3);
        $enrolledIds = collect($resClassStudents->json('data'))->pluck('student_id')->all();
        $this->assertEqualsCanonicalizing([$student1Id, $student2Id, $student3Id], $enrolledIds);

        // Vérifier que ces étudiants n'apparaissent PLUS dans unassigned pour L1
        $resUnassignedForClass1 = $this->withToken($directorToken)
            ->getJson("/api/director/students/unassigned?class_id={$class1Id}&search=ETU-TEST-00");
        $resUnassignedForClass1->assertStatus(200)
            ->assertJsonPath('count', 0);

        // 7 & 9. Transfert de student3 vers L2 Informatique & vérification de l'actualisation des effectifs
        $resTransfer = $this->withToken($directorToken)->putJson("/api/director/students/{$student3Id}/class", [
            'class_id' => $class2Id,
        ]);
        $resTransfer->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.class.id', $class2Id);

        // L1 doit passer de 3 à 2 étudiants actifs, et L2 de 0 à 1 étudiant actif
        $this->withToken($directorToken)->getJson("/api/director/classes/{$class1Id}/students")
            ->assertStatus(200)
            ->assertJsonPath('count', 2);
        $this->withToken($directorToken)->getJson("/api/director/classes/{$class2Id}/students")
            ->assertStatus(200)
            ->assertJsonPath('count', 1);

        // Retrait de student2 de L1
        $this->withToken($directorToken)->deleteJson("/api/director/classes/{$class1Id}/students/{$student2Id}")
            ->assertStatus(200)
            ->assertJsonPath('data.active_students_count', 1);

        // 10. Synchronisation avec l'espace Enseignant & refus 403 pour enseignant non affecté
        $teacher1 = Teacher::whereHas('user', fn($q) => $q->where('email', 'prof.martin@schoolattendance.test'))->first();
        $subject = Subject::first();

        // Affecter Prof. Martin uniquement à L1 Informatique (et PAS à L2)
        $this->withToken($directorToken)->postJson('/api/director/assignments', [
            'teacher_id' => $teacher1->id,
            'class_id' => $class1Id,
            'subject_id' => $subject->id,
            'academic_year' => '2025-2026',
        ])->assertStatus(201);

        // Prof. Martin se connecte et consulte Mes Classes (/api/teacher/courses)
        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');
        $resMartinCourses = $this->withToken($martinToken)->getJson('/api/teacher/courses');
        $resMartinCourses->assertStatus(200);
        $class1Course = collect($resMartinCourses->json('data'))->firstWhere('class.id', $class1Id);
        $this->assertNotNull($class1Course);
        $this->assertEquals(1, $class1Course['class']['students_count']);

        // Prof. Martin consulte les étudiants de sa classe L1 -> autorisé (200) et voit uniquement student1
        $resMartinStudents = $this->withToken($martinToken)->getJson("/api/teacher/classes/{$class1Id}/students");
        $resMartinStudents->assertStatus(200)
            ->assertJsonPath('count', 1)
            ->assertJsonPath('data.0.id', $student1Id);

        // Prof. Martin tente de consulter L2 (non affectée) -> refus strict 403
        $this->withToken($martinToken)->getJson("/api/teacher/classes/{$class2Id}/students")
            ->assertStatus(403);

        // Prof. Dupont (non affecté à L1) tente de consulter L1 -> refus strict 403
        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');
        $this->withToken($dupontToken)->getJson("/api/teacher/classes/{$class1Id}/students")
            ->assertStatus(403);

        // Vérification RBAC : un enseignant ne peut pas appeler les endpoints d'affectation Directeur (403)
        $this->withToken($martinToken)->postJson("/api/director/classes/{$class1Id}/students", [
            'student_ids' => [$student2Id],
        ])->assertStatus(403);
        $this->withToken($martinToken)->getJson('/api/director/students/unassigned')
            ->assertStatus(403);
        $this->withToken($martinToken)->putJson("/api/director/students/{$student1Id}/class", [
            'class_id' => $class2Id,
        ])->assertStatus(403);
    }

    /**
     * Vérifier les erreurs 404 et 422 propres sur les endpoints d'affectation.
     */
    public function test_validation_and_not_found_handling(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $existingClass = SchoolClass::first();

        // Classe inexistante -> 404
        $this->withToken($directorToken)->getJson('/api/director/classes/999999/students')->assertStatus(404);
        $this->withToken($directorToken)->postJson('/api/director/classes/999999/students', ['student_ids' => [1]])->assertStatus(404);

        // Tableau vide -> 422
        $this->withToken($directorToken)->postJson("/api/director/classes/{$existingClass->id}/students", [
            'student_ids' => [],
        ])->assertStatus(422);

        // Étudiant inexistant dans le transfert -> 404
        $this->withToken($directorToken)->putJson('/api/director/students/999999/class', [
            'class_id' => $existingClass->id,
        ])->assertStatus(404);

        // Retrait d'un étudiant non inscrit dans la classe -> 404
        $this->withToken($directorToken)->deleteJson("/api/director/classes/{$existingClass->id}/students/999999")
            ->assertStatus(404);
    }
}
