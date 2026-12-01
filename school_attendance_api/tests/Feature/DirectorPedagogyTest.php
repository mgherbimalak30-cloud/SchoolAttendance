<?php

namespace Tests\Feature;

use App\Models\SchoolClass;
use App\Models\Session;
use App\Models\Student;
use App\Models\Subject;
use App\Models\Teacher;
use App\Models\TeachingAssignment;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class DirectorPedagogyTest extends TestCase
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
    public function test_pedagogy_routes_require_authentication(): void
    {
        $this->getJson('/api/director/subjects')->assertStatus(401);
        $this->getJson('/api/director/classes')->assertStatus(401);
        $this->getJson('/api/director/assignments')->assertStatus(401);
        $this->getJson('/api/director/sessions')->assertStatus(401);
    }

    /**
     * 2. Test gestion complète des matières (CRUD)
     */
    public function test_director_can_manage_subjects(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        // Créer une nouvelle matière
        $resCreate = $this->withToken($directorToken)->postJson('/api/director/subjects', [
            'code' => 'INFO999',
            'name' => 'Intelligence Artificielle Avancée',
            'description' => 'Deep Learning et LLMs',
            'coefficient' => 4.00,
        ]);

        $resCreate->assertStatus(201)
            ->assertJson([
                'success' => true,
                'data' => [
                    'code' => 'INFO999',
                    'name' => 'Intelligence Artificielle Avancée',
                ],
            ]);

        $subjectId = $resCreate->json('data.id');

        // Modifier la matière
        $resUpdate = $this->withToken($directorToken)->putJson("/api/director/subjects/{$subjectId}", [
            'coefficient' => 5.00,
        ]);
        $resUpdate->assertStatus(200);
        $this->assertEquals(5.00, Subject::find($subjectId)->coefficient);

        // Supprimer la matière non affectée
        $resDelete = $this->withToken($directorToken)->deleteJson("/api/director/subjects/{$subjectId}");
        $resDelete->assertStatus(200);
        $this->assertNull(Subject::find($subjectId));

        // Refus de suppression sur une matière déjà affectée
        $assignedSubject = Subject::first();
        $resRefused = $this->withToken($directorToken)->deleteJson("/api/director/subjects/{$assignedSubject->id}");
        $resRefused->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Impossible de supprimer cette matière : elle est déjà rattachée à des affectations de cours.',
            ]);
    }

    /**
     * 3. Test gestion complète des classes (CRUD)
     */
    public function test_director_can_manage_classes(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        // Créer une nouvelle classe
        $resCreate = $this->withToken($directorToken)->postJson('/api/director/classes', [
            'name' => 'Master 2 Data Science',
            'level' => 'Master 2',
            'academic_year' => '2024-2025',
        ]);

        $resCreate->assertStatus(201);
        $classId = $resCreate->json('data.id');

        // Détails de la classe
        $resShow = $this->withToken($directorToken)->getJson("/api/director/classes/{$classId}");
        $resShow->assertStatus(200);

        // Modifier
        $resUpdate = $this->withToken($directorToken)->putJson("/api/director/classes/{$classId}", [
            'name' => 'Master 2 IA & Data Science',
        ]);
        $resUpdate->assertStatus(200);
        $this->assertEquals('Master 2 IA & Data Science', SchoolClass::find($classId)->name);

        // Supprimer
        $resDelete = $this->withToken($directorToken)->deleteJson("/api/director/classes/{$classId}");
        $resDelete->assertStatus(200);
        $this->assertNull(SchoolClass::find($classId));
    }

    /**
     * 4. Test inscription et retrait d'un étudiant d'une classe
     */
    public function test_director_can_enroll_and_remove_student(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $student = Student::first();
        $class = SchoolClass::where('name', 'M1 Génie Logiciel')->first();

        // Inscrire dans M1
        $resEnroll = $this->withToken($directorToken)->postJson('/api/director/enrollments', [
            'student_id' => $student->id,
            'class_id' => $class->id,
            'academic_year' => '2024-2025',
            'status' => 'ACTIF',
        ]);

        $resEnroll->assertStatus(200)
            ->assertJson([
                'success' => true,
                'data' => [
                    'student_id' => $student->id,
                    'class_id' => $class->id,
                ],
            ]);

        $enrollmentId = $resEnroll->json('data.id');

        // Retirer l'inscription
        $resRemove = $this->withToken($directorToken)->deleteJson("/api/director/enrollments/{$enrollmentId}");
        $resRemove->assertStatus(200);
    }

    /**
     * 5. Test affectations d'enseignement et prévention des doublons
     */
    public function test_director_can_manage_teaching_assignments(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $teacher = Teacher::where('teacher_number', 'ENS2024002')->first(); // Prof. Dupont
        $subject = Subject::where('code', 'INFO301')->first();
        $class = SchoolClass::where('name', 'M1 Génie Logiciel')->first();

        // Créer une nouvelle affectation
        $resCreate = $this->withToken($directorToken)->postJson('/api/director/assignments', [
            'teacher_id' => $teacher->id,
            'subject_id' => $subject->id,
            'class_id' => $class->id,
            'academic_year' => '2024-2025',
        ]);

        $resCreate->assertStatus(201);
        $assignmentId = $resCreate->json('data.id');

        // Tentative de doublon identique
        $resDuplicate = $this->withToken($directorToken)->postJson('/api/director/assignments', [
            'teacher_id' => $teacher->id,
            'subject_id' => $subject->id,
            'class_id' => $class->id,
            'academic_year' => '2024-2025',
        ]);
        $resDuplicate->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Cette affectation d\'enseignement existe déjà pour cette année académique.',
            ]);

        // Supprimer l'affectation non utilisée
        $resDelete = $this->withToken($directorToken)->deleteJson("/api/director/assignments/{$assignmentId}");
        $resDelete->assertStatus(200);
    }

    /**
     * 6. Test planification, modification et annulation d'une séance
     */
    public function test_director_can_manage_sessions_and_timetable(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $assignment = TeachingAssignment::first();

        // Planifier une séance
        $resCreate = $this->withToken($directorToken)->postJson('/api/director/sessions', [
            'teaching_assignment_id' => $assignment->id,
            'session_date' => now()->addDays(5)->format('Y-m-d'),
            'start_time' => '09:00',
            'end_time' => '11:00',
            'room' => 'Amphi C',
            'status' => 'PLANIFIEE',
        ]);

        $resCreate->assertStatus(201)
            ->assertJson([
                'success' => true,
                'data' => [
                    'room' => 'Amphi C',
                    'status' => 'PLANIFIEE',
                ],
            ]);

        $sessionId = $resCreate->json('data.id');

        // Mettre à jour la salle et les horaires
        $resUpdate = $this->withToken($directorToken)->putJson("/api/director/sessions/{$sessionId}", [
            'room' => 'Salle TP 5',
        ]);
        $resUpdate->assertStatus(200);
        $this->assertEquals('Salle TP 5', Session::find($sessionId)->room);

        // Annuler la séance
        $resCancel = $this->withToken($directorToken)->patchJson("/api/director/sessions/{$sessionId}/cancel");
        $resCancel->assertStatus(200)
            ->assertJson([
                'success' => true,
                'data' => [
                    'status' => 'ANNULEE',
                ],
            ]);
        $this->assertEquals('ANNULEE', Session::find($sessionId)->status);

        // Consultation de l'emploi du temps global
        $resTimetable = $this->withToken($directorToken)->getJson('/api/director/timetable');
        $resTimetable->assertStatus(200);
        $this->assertGreaterThanOrEqual(1, $resTimetable->json('count'));

        // Supprimer la séance annulée
        $resDelete = $this->withToken($directorToken)->deleteJson("/api/director/sessions/{$sessionId}");
        $resDelete->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Séance supprimée avec succès.',
            ]);
        $this->assertNull(Session::find($sessionId));
    }

    /**
     * 7. Test détection des conflits d'horaires (Classe et Enseignant)
     */
    public function test_director_session_conflicts_detection(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $assignment = TeachingAssignment::first();
        $targetDate = now()->addDays(10)->format('Y-m-d');

        // Créer une première séance : 14h00 à 16h00
        $resFirst = $this->withToken($directorToken)->postJson('/api/director/sessions', [
            'teaching_assignment_id' => $assignment->id,
            'session_date' => $targetDate,
            'start_time' => '14:00',
            'end_time' => '16:00',
            'room' => 'Salle 101',
        ]);
        $resFirst->assertStatus(201);
        $firstSessionId = $resFirst->json('data.id');

        // Conflit : tentative de planification d'une séance chevauchante pour la même classe (15h00 - 17h00)
        $resConflictClass = $this->withToken($directorToken)->postJson('/api/director/sessions', [
            'teaching_assignment_id' => $assignment->id,
            'session_date' => $targetDate,
            'start_time' => '15:00',
            'end_time' => '17:00',
            'room' => 'Salle 102',
        ]);
        $resConflictClass->assertStatus(422)
            ->assertJson([
                'success' => false,
            ]);
        $this->assertStringContainsString('Conflit d\'horaire', $resConflictClass->json('message'));

        // Valider l'interdiction de fin avant début (16:00 -> 14:00)
        $resInvalidTime = $this->withToken($directorToken)->postJson('/api/director/sessions', [
            'teaching_assignment_id' => $assignment->id,
            'session_date' => $targetDate,
            'start_time' => '16:00',
            'end_time' => '14:00',
            'room' => 'Salle 103',
        ]);
        $resInvalidTime->assertStatus(422);

        // Nettoyer la séance de test
        $this->withToken($directorToken)->deleteJson("/api/director/sessions/{$firstSessionId}")->assertStatus(200);
    }

    /**
     * 8. Test complet : Conflits enseignant, séances simultanées indépendantes, mise à jour sans auto-conflit et visibilité par rôle
     */
    public function test_full_timetable_conflicts_and_role_isolation(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $targetDate = now()->addDays(15)->format('Y-m-d');

        // 1. Créer deux nouvelles classes et une nouvelle matière
        $classAId = $this->withToken($directorToken)->postJson('/api/director/classes', [
            'name' => 'Test Classe A',
            'level' => 'Licence 3',
            'academic_year' => '2024-2025',
        ])->assertStatus(201)->json('data.id');

        $classBId = $this->withToken($directorToken)->postJson('/api/director/classes', [
            'name' => 'Test Classe B',
            'level' => 'Master 1',
            'academic_year' => '2024-2025',
        ])->assertStatus(201)->json('data.id');

        $subjectId = $this->withToken($directorToken)->postJson('/api/director/subjects', [
            'name' => 'Génie Logiciel Avancé',
            'code' => 'GLA501',
            'coefficient' => 3.5,
        ])->assertStatus(201)->json('data.id');

        $teachers = Teacher::orderBy('id')->take(2)->get();
        $teacher1 = $teachers[0];
        $teacher2 = $teachers[1];

        // 2. Créer une séance directement via class_id, subject_id, teacher_id (auto-affectation)
        $resSessionA = $this->withToken($directorToken)->postJson('/api/director/sessions', [
            'class_id' => $classAId,
            'subject_id' => $subjectId,
            'teacher_id' => $teacher1->id,
            'session_date' => $targetDate,
            'start_time' => '08:30',
            'end_time' => '10:30',
            'room' => 'Salle A1',
        ]);
        $resSessionA->assertStatus(201);
        $sessionAId = $resSessionA->json('data.id');

        // 3. Conflit ENSEIGNANT : même enseignant, classe différente, créneau chevauchant (09:30 - 11:30)
        $resTeacherConflict = $this->withToken($directorToken)->postJson('/api/director/sessions', [
            'class_id' => $classBId,
            'subject_id' => $subjectId,
            'teacher_id' => $teacher1->id,
            'session_date' => $targetDate,
            'start_time' => '09:30',
            'end_time' => '11:30',
            'room' => 'Salle B1',
        ]);
        $resTeacherConflict->assertStatus(422);
        $this->assertStringContainsString('enseignant', strtolower($resTeacherConflict->json('message')));

        // 4. Conflit CLASSE : même classe, enseignant différent, créneau chevauchant (09:00 - 10:00)
        $resClassConflict = $this->withToken($directorToken)->postJson('/api/director/sessions', [
            'class_id' => $classAId,
            'subject_id' => $subjectId,
            'teacher_id' => $teacher2->id,
            'session_date' => $targetDate,
            'start_time' => '09:00',
            'end_time' => '10:00',
            'room' => 'Salle A2',
        ]);
        $resClassConflict->assertStatus(422);
        $this->assertStringContainsString('classe', strtolower($resClassConflict->json('message')));

        // 5. Séance simultanée AUTORISÉE : classe différente ET enseignant différent au même créneau
        $resSimultaneous = $this->withToken($directorToken)->postJson('/api/director/sessions', [
            'class_id' => $classBId,
            'subject_id' => $subjectId,
            'teacher_id' => $teacher2->id,
            'session_date' => $targetDate,
            'start_time' => '08:30',
            'end_time' => '10:30',
            'room' => 'Salle B2',
        ]);
        $resSimultaneous->assertStatus(201);
        $sessionBId = $resSimultaneous->json('data.id');

        // 6. Modification de la séance A sans s'auto-détecter en conflit (ex: 08:30 - 10:45)
        $resUpdateSelf = $this->withToken($directorToken)->putJson("/api/director/sessions/{$sessionAId}", [
            'end_time' => '10:45',
            'room' => 'Amphi Principal',
        ]);
        $resUpdateSelf->assertStatus(200)
            ->assertJsonPath('data.room', 'Amphi Principal')
            ->assertJsonPath('data.end_time', '10:45');

        // 7. Affectation d'un étudiant à Classe A via PUT student et vérification de visibilité stricte
        $student = Student::whereHas('user', fn($q) => $q->where('email', 'yasmine@schoolattendance.test'))->first();
        $this->withToken($directorToken)->putJson("/api/director/students/{$student->id}", [
            'class_id' => $classAId,
        ])->assertStatus(200);

        // Étudiant Yasmine consulte son emploi du temps : voit sessionAId mais PAS sessionBId
        $this->app['auth']->forgetGuards();
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');
        $resStudentTt = $this->withToken($studentToken)->getJson("/api/student/timetable?start_date={$targetDate}&end_date={$targetDate}");
        $resStudentTt->assertStatus(200);
        $studentSessionIds = collect($resStudentTt->json('data'))->pluck('id')->all();
        $this->assertContains($sessionAId, $studentSessionIds);
        $this->assertNotContains($sessionBId, $studentSessionIds);

        // Enseignant 1 consulte son emploi du temps : voit sessionAId mais PAS sessionBId
        $this->app['auth']->forgetGuards();
        $teacher1Token = $this->authenticateAs($teacher1->user->email);
        $resTeacherTt = $this->withToken($teacher1Token)->getJson("/api/teacher/timetable?start_date={$targetDate}&end_date={$targetDate}");
        $resTeacherTt->assertStatus(200);
        $teacherSessionIds = collect($resTeacherTt->json('data'))->pluck('id')->all();
        $this->assertContains($sessionAId, $teacherSessionIds);
        $this->assertNotContains($sessionBId, $teacherSessionIds);

        // Étudiant et Enseignant ne peuvent PAS créer/modifier/supprimer une séance (403)
        $this->withToken($teacher1Token)->deleteJson("/api/director/sessions/{$sessionAId}")->assertStatus(403);
        $this->app['auth']->forgetGuards();
        $this->withToken($studentToken)->postJson('/api/director/sessions', [
            'class_id' => $classAId,
            'subject_id' => $subjectId,
            'teacher_id' => $teacher1->id,
            'session_date' => $targetDate,
            'start_time' => '14:00',
            'end_time' => '15:00',
            'room' => 'Salle Z',
        ])->assertStatus(403);
    }

    /**
     * 9. Test inscription groupée d'étudiants dans une classe
     */
    public function test_director_can_bulk_enroll_students(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $class = SchoolClass::create([
            'name' => 'Classe Bulk Test',
            'level' => 'Licence 3',
            'academic_year' => '2025-2026',
        ]);
        $student = Student::first();

        $resBulk = $this->withToken($directorToken)->postJson("/api/director/classes/{$class->id}/enroll-students", [
            'student_ids' => [$student->id],
        ]);

        $resBulk->assertStatus(200)
            ->assertJson([
                'success' => true,
            ]);
        $this->assertStringContainsString('inscrit(s) avec succès', $resBulk->json('message'));
    }

    /**
     * 10. Test planification récurrente (repeat_weeks) et duplication d'une semaine d'emploi du temps
     */
    public function test_director_can_schedule_recurring_and_duplicate_week(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $assignment = TeachingAssignment::first();
        $baseMonday = now()->next('Monday')->addWeeks(8)->format('Y-m-d');

        // 1. Créer une séance répétée sur 3 semaines consécutives
        $resRec = $this->withToken($directorToken)->postJson('/api/director/sessions', [
            'teaching_assignment_id' => $assignment->id,
            'session_date' => $baseMonday,
            'start_time' => '10:00',
            'end_time' => '12:00',
            'room' => 'Amphi Rec',
            'repeat_weeks' => 3,
        ]);
        $resRec->assertStatus(201)
            ->assertJsonPath('created_count', 3);

        // Vérifier que les 3 dates existent bien en base
        $this->assertEquals(
            3,
            Session::where('teaching_assignment_id', $assignment->id)
                ->where('room', 'Amphi Rec')
                ->count()
        );

        // 2. Dupliquer la 3ème semaine vers la 4ème semaine (+1 semaine)
        $thirdWeekStart = \Carbon\Carbon::parse($baseMonday)->addWeeks(2)->format('Y-m-d');
        $resDup = $this->withToken($directorToken)->postJson('/api/director/timetable/duplicate-week', [
            'source_week_start' => $thirdWeekStart,
            'weeks_count' => 1,
            'class_id' => $assignment->class_id,
        ]);
        $resDup->assertStatus(200)
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.created_count', 1);
    }
}
