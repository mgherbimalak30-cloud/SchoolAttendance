<?php

namespace Tests\Feature;

use App\Models\AttendanceRecord;
use App\Models\Complaint;
use App\Models\ComplaintAttachment;
use App\Models\Session;
use App\Models\Student;
use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class StudentComplaintsTest extends TestCase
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
    public function test_complaints_routes_require_authentication(): void
    {
        $this->getJson('/api/student/complaints')->assertStatus(401);
        $this->getJson('/api/student/complaints/1')->assertStatus(401);
        $this->postJson('/api/student/complaints', [])->assertStatus(401);
    }

    /**
     * 2. Test refus pour enseignant et directeur (403)
     */
    public function test_complaints_routes_forbidden_for_teacher_and_director(): void
    {
        $teacherToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $this->withToken($teacherToken)->getJson('/api/student/complaints')->assertStatus(403);
        $this->withToken($teacherToken)->postJson('/api/student/complaints', [])->assertStatus(403);

        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $this->withToken($directorToken)->getJson('/api/student/complaints')->assertStatus(403);
    }

    /**
     * 3. Test validations des champs (422)
     */
    public function test_submit_complaint_validation_errors(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        // Champs obligatoires vides
        $response = $this->withToken($studentToken)->postJson('/api/student/complaints', []);
        $response->assertStatus(422)
            ->assertJsonValidationErrors(['attendance_record_id', 'subject', 'description']);

        // Type de fichier invalide (ex: .txt ou exécutable)
        Storage::fake('public');
        $fakeInvalidFile = UploadedFile::fake()->create('script.php', 100, 'text/plain');

        $response = $this->withToken($studentToken)->postJson('/api/student/complaints', [
            'attendance_record_id' => 1,
            'subject' => 'Objet valide',
            'description' => 'Description détaillée valide',
            'attachment' => $fakeInvalidFile,
        ]);
        $response->assertStatus(422)
            ->assertJsonValidationErrors(['attachment']);
    }

    /**
     * 4. Test refus si l'émargement appartient à un autre étudiant (403)
     */
    public function test_student_cannot_complain_on_other_student_attendance(): void
    {
        // Karim (student 2) essaie de contester l'absence de Yasmine (student 1)
        $yasmineRecord = AttendanceRecord::where('student_id', 1)->first();
        $karimToken = $this->authenticateAs('karim@schoolattendance.test');

        $response = $this->withToken($karimToken)->postJson('/api/student/complaints', [
            'attendance_record_id' => $yasmineRecord->id,
            'subject' => 'Tentative contestation',
            'description' => 'Je tente de justifier pour un collègue',
        ]);

        $response->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas autorisé à soumettre une réclamation pour cet émargement.',
            ]);
    }

    /**
     * 5. Test refus de réclamation sur un émargement PRESENT (422)
     */
    public function test_student_cannot_complain_on_present_record(): void
    {
        // Karim a un enregistrement PRESENT
        $karimRecord = AttendanceRecord::where('student_id', 2)->where('status', 'PRESENT')->first();
        $karimToken = $this->authenticateAs('karim@schoolattendance.test');

        $response = $this->withToken($karimToken)->postJson('/api/student/complaints', [
            'attendance_record_id' => $karimRecord->id,
            'subject' => 'Réclamation inutile',
            'description' => 'Je conteste une présence',
        ]);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Impossible de déposer une réclamation pour une séance où vous êtes marqué présent.',
            ]);
    }

    /**
     * 6. Test refus de double réclamation pour le même émargement (422)
     */
    public function test_student_cannot_submit_duplicate_complaint(): void
    {
        // Yasmine a déjà une réclamation dans le seeder
        $yasmineRecord = AttendanceRecord::where('student_id', 1)->where('status', 'ABSENT')->first();
        $yasmineToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $response = $this->withToken($yasmineToken)->postJson('/api/student/complaints', [
            'attendance_record_id' => $yasmineRecord->id,
            'subject' => 'Seconde réclamation',
            'description' => 'Je renvoie une réclamation identique',
        ]);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Une réclamation ou un justificatif a déjà été déposé pour cet émargement.',
            ]);
    }

    /**
     * 7. Test soumission réussie d'une réclamation avec justificatif PDF (201)
     */
    public function test_student_can_successfully_submit_complaint_with_file(): void
    {
        Storage::fake('public');

        // Créer une nouvelle absence pour Karim (student 2) sans réclamation
        $session = Session::where('status', 'PLANIFIEE')->first();
        $karim = User::where('email', 'karim@schoolattendance.test')->first()->student;

        $newRecord = AttendanceRecord::create([
            'session_id' => $session->id,
            'student_id' => $karim->id,
            'status' => 'ABSENT',
            'declared_by_student' => true,
            'justification_status' => 'AUCUN',
            'teacher_confirmed' => false,
            'student_reason' => 'Absence justifiée par certificat',
        ]);

        $karimToken = $this->authenticateAs('karim@schoolattendance.test');

        $fakePdf = UploadedFile::fake()->create('ordonnance_medicale.pdf', 150, 'application/pdf');

        $response = $this->withToken($karimToken)->postJson('/api/student/complaints', [
            'attendance_record_id' => $newRecord->id,
            'subject' => 'Justificatif absence médicale',
            'description' => 'Veuillez trouver ci-joint l\'ordonnance et l\'arrêt médical délivré par mon médecin.',
            'attachment' => $fakePdf,
        ]);

        $response->assertStatus(201)
            ->assertJson([
                'success' => true,
                'message' => 'Réclamation et justificatif transmis avec succès.',
                'data' => [
                    'attendance_record_id' => $newRecord->id,
                    'subject' => 'Justificatif absence médicale',
                    'status' => 'EN_ATTENTE',
                ],
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'id',
                    'attendance_record_id',
                    'subject',
                    'description',
                    'status',
                    'attachments' => [
                        '*' => [
                            'id',
                            'original_filename',
                            'mime_type',
                            'file_size',
                            'download_url',
                        ],
                    ],
                ],
            ]);

        // Vérifier l'enregistrement en base
        $this->assertDatabaseHas('complaints', [
            'attendance_record_id' => $newRecord->id,
            'subject' => 'Justificatif absence médicale',
            'status' => 'EN_ATTENTE',
        ]);

        $this->assertDatabaseHas('complaint_attachments', [
            'original_filename' => 'ordonnance_medicale.pdf',
        ]);

        // Vérifier la mise à jour de l'émargement
        $this->assertEquals('EN_ATTENTE', $newRecord->fresh()->justification_status);

        // Vérifier la trace d'audit
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'STUDENT_SUBMIT_COMPLAINT',
            'entity_type' => 'Complaint',
        ]);
    }

    /**
     * 8. Test alias d'URL /api/student/absences/{id}/justify
     */
    public function test_submit_complaint_via_justify_alias_url(): void
    {
        Storage::fake('public');

        $session = Session::where('status', 'PLANIFIEE')->first();
        $karim = User::where('email', 'karim@schoolattendance.test')->first()->student;

        $record = AttendanceRecord::create([
            'session_id' => $session->id,
            'student_id' => $karim->id,
            'status' => 'RETARD',
            'declared_by_student' => false,
            'justification_status' => 'AUCUN',
            'teacher_confirmed' => true,
        ]);

        $karimToken = $this->authenticateAs('karim@schoolattendance.test');

        $fakeJpg = UploadedFile::fake()->create('attestation_sncf.jpg', 120, 'image/jpeg');

        $response = $this->withToken($karimToken)->postJson("/api/student/absences/{$record->id}/justify", [
            'subject' => 'Retard causé par perturbation de train',
            'description' => 'Problème d\'aiguillage sur la ligne, attestation fournie.',
            'attachment' => $fakeJpg,
        ]);

        $response->assertStatus(201)
            ->assertJson([
                'success' => true,
                'message' => 'Réclamation et justificatif transmis avec succès.',
            ]);
    }

    /**
     * 9. Test récupération de la liste des réclamations avec filtre par statut (200)
     */
    public function test_student_can_list_own_complaints_with_status_filter(): void
    {
        $yasmineToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $response = $this->withToken($yasmineToken)->getJson('/api/student/complaints');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Liste des réclamations récupérée avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'count',
                'data' => [
                    '*' => [
                        'id',
                        'subject',
                        'description',
                        'status',
                        'attendance_record',
                        'attachments',
                    ],
                ],
            ]);

        $this->assertEquals(1, $response->json('count'));

        // Filtre par statut EN_ATTENTE
        $resFilter = $this->withToken($yasmineToken)->getJson('/api/student/complaints?status=EN_ATTENTE');
        $resFilter->assertStatus(200);
        $this->assertEquals(1, $resFilter->json('count'));

        // Filtre par statut ACCEPTEE (0 résultat dans le seeder initial)
        $resEmpty = $this->withToken($yasmineToken)->getJson('/api/student/complaints?status=ACCEPTEE');
        $resEmpty->assertStatus(200);
        $this->assertEquals(0, $resEmpty->json('count'));
    }

    /**
     * 10. Test consultation du détail d'une réclamation (200) et isolation (403)
     */
    public function test_student_can_view_complaint_detail_and_cannot_view_others(): void
    {
        $yasmineToken = $this->authenticateAs('yasmine@schoolattendance.test');
        $yasmineComplaint = Complaint::first();

        // Yasmine consulte sa réclamation
        $response = $this->withToken($yasmineToken)->getJson("/api/student/complaints/{$yasmineComplaint->id}");
        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'data' => [
                    'id' => $yasmineComplaint->id,
                    'subject' => $yasmineComplaint->subject,
                ],
            ]);

        // Karim tente de consulter la réclamation de Yasmine (403)
        $this->app['auth']->forgetGuards();
        $karimToken = $this->authenticateAs('karim@schoolattendance.test');
        $this->withToken($karimToken)
            ->getJson("/api/student/complaints/{$yasmineComplaint->id}")
            ->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'avez pas accès à cette réclamation.',
            ]);
    }

    /**
     * 11. Test téléchargement sécurisé de pièce jointe (200) et isolation (403)
     */
    public function test_secure_download_of_complaint_attachment(): void
    {
        Storage::fake('public');

        $complaint = Complaint::first();
        $fakePath = 'justifications/certificat_test.pdf';
        Storage::disk('public')->put($fakePath, 'Contenu du certificat médical');

        $attachment = ComplaintAttachment::create([
            'complaint_id' => $complaint->id,
            'file_path' => $fakePath,
            'original_filename' => 'certificat_test.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 1024,
        ]);

        $yasmineToken = $this->authenticateAs('yasmine@schoolattendance.test');

        // Yasmine télécharge sa pièce jointe
        $response = $this->withToken($yasmineToken)
            ->get("/api/student/complaints/{$complaint->id}/attachments/{$attachment->id}/download");

        $response->assertStatus(200);

        // Karim tente de télécharger la pièce jointe de Yasmine (403)
        $this->app['auth']->forgetGuards();
        $karimToken = $this->authenticateAs('karim@schoolattendance.test');
        $resForbidden = $this->withToken($karimToken)
            ->getJson("/api/student/complaints/{$complaint->id}/attachments/{$attachment->id}/download");

        $resForbidden->assertStatus(403);
    }
}
