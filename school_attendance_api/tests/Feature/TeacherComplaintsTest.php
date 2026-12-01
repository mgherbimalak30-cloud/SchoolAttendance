<?php

namespace Tests\Feature;

use App\Models\Complaint;
use App\Models\ComplaintAttachment;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class TeacherComplaintsTest extends TestCase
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
    public function test_teacher_complaints_require_authentication(): void
    {
        $this->getJson('/api/teacher/complaints')->assertStatus(401);
        $this->getJson('/api/teacher/complaints/1')->assertStatus(401);
        $this->putJson('/api/teacher/complaints/1/comment', [])->assertStatus(401);
    }

    /**
     * 2. Test refus pour étudiant (403)
     */
    public function test_teacher_complaints_forbidden_for_student(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $this->withToken($studentToken)->getJson('/api/teacher/complaints')->assertStatus(403);
        $this->withToken($studentToken)->putJson('/api/teacher/complaints/1/comment', [])->assertStatus(403);
    }

    /**
     * 3. Test consultation des réclamations concernant ses cours (200)
     */
    public function test_teacher_can_fetch_complaints_with_filters(): void
    {
        // Yasmine a une réclamation concernant la séance de Prof. Martin
        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)->getJson('/api/teacher/complaints');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Réclamations relatives aux cours de l\'enseignant récupérées avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'count',
                'data' => [
                    '*' => [
                        'id',
                        'subject',
                        'description',
                        'status',
                        'teacher_comment',
                        'attendance_record',
                        'attachments',
                    ],
                ],
            ]);

        $this->assertEquals(1, $response->json('count'));

        // Filtre par statut EN_ATTENTE
        $resPending = $this->withToken($martinToken)->getJson('/api/teacher/complaints?status=EN_ATTENTE');
        $resPending->assertStatus(200);
        $this->assertEquals(1, $resPending->json('count'));

        // Prof. Dupont n'a aucune réclamation pour ses séances (0 résultat)
        $this->app['auth']->forgetGuards();
        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');

        $resDupont = $this->withToken($dupontToken)->getJson('/api/teacher/complaints');
        $resDupont->assertStatus(200);
        $this->assertEquals(0, $resDupont->json('count'));
    }

    /**
     * 4. Test consultation du détail d'une réclamation (200) et isolation (403)
     */
    public function test_teacher_can_view_complaint_detail_and_cannot_view_others(): void
    {
        $complaint = Complaint::whereHas('attendanceRecord.session.assignment', function ($q) {
            $q->where('teacher_id', 1);
        })->first();

        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)->getJson("/api/teacher/complaints/{$complaint->id}");

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'data' => [
                    'id' => $complaint->id,
                    'subject' => $complaint->subject,
                ],
            ]);

        // Prof. Dupont tente de consulter cette réclamation (403)
        $this->app['auth']->forgetGuards();
        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');

        $resForbidden = $this->withToken($dupontToken)->getJson("/api/teacher/complaints/{$complaint->id}");
        $resForbidden->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant de la séance contestée.',
            ]);
    }

    /**
     * 5. Test ajout de commentaire et acceptation de la réclamation (200)
     */
    public function test_teacher_can_review_and_accept_complaint(): void
    {
        $complaint = Complaint::whereHas('attendanceRecord.session.assignment', function ($q) {
            $q->where('teacher_id', 1);
        })->first();

        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)->putJson("/api/teacher/complaints/{$complaint->id}/comment", [
            'teacher_comment' => 'Certificat médical vérifié et conforme, absence validée.',
            'status' => 'ACCEPTEE',
        ]);

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Avis et décision de l\'enseignant enregistrés avec succès.',
                'data' => [
                    'id' => $complaint->id,
                    'status' => 'ACCEPTEE',
                    'teacher_comment' => 'Certificat médical vérifié et conforme, absence validée.',
                ],
            ]);

        // Vérifier la mise à jour de la réclamation
        $this->assertEquals('ACCEPTEE', $complaint->fresh()->status);
        $this->assertNotNull($complaint->fresh()->resolved_at);

        // Vérifier la mise à jour automatique de l'émargement en JUSTIFIEE
        $this->assertEquals('JUSTIFIEE', $complaint->attendanceRecord->fresh()->justification_status);

        // Vérifier l'audit log
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'TEACHER_REVIEW_COMPLAINT',
            'entity_type' => 'Complaint',
            'entity_id' => $complaint->id,
        ]);
    }

    /**
     * 6. Test téléchargement sécurisé du justificatif par l'enseignant (200) et isolation (403)
     */
    public function test_teacher_can_download_complaint_attachment_and_isolation(): void
    {
        Storage::fake('public');

        $complaint = Complaint::first();
        $fakePath = 'justifications/certificat_prof_test.pdf';
        Storage::disk('public')->put($fakePath, 'Fichier médical confidentiel');

        $attachment = ComplaintAttachment::create([
            'complaint_id' => $complaint->id,
            'file_path' => $fakePath,
            'original_filename' => 'certificat_prof_test.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 2048,
        ]);

        // Prof. Martin (enseignant responsable) télécharge
        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');

        $response = $this->withToken($martinToken)
            ->get("/api/teacher/complaints/{$complaint->id}/attachments/{$attachment->id}/download");

        $response->assertStatus(200);

        // Prof. Dupont tente de télécharger (403)
        $this->app['auth']->forgetGuards();
        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');

        $resForbidden = $this->withToken($dupontToken)
            ->getJson("/api/teacher/complaints/{$complaint->id}/attachments/{$attachment->id}/download");

        $resForbidden->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de ce cours.',
            ]);
    }
}
