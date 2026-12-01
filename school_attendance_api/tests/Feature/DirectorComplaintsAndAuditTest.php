<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\Complaint;
use App\Models\ComplaintAttachment;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class DirectorComplaintsAndAuditTest extends TestCase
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
    public function test_complaints_and_audit_require_authentication(): void
    {
        $this->getJson('/api/director/complaints')->assertStatus(401);
        $this->getJson('/api/director/complaints/1')->assertStatus(401);
        $this->putJson('/api/director/complaints/1/decision', [])->assertStatus(401);
        $this->getJson('/api/director/audit-logs')->assertStatus(401);
    }

    /**
     * 2. Test refus pour étudiant et enseignant (403)
     */
    public function test_complaints_and_audit_forbidden_for_student_and_teacher(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');
        $this->withToken($studentToken)->getJson('/api/director/complaints')->assertStatus(403);
        $this->withToken($studentToken)->getJson('/api/director/audit-logs')->assertStatus(403);

        $this->app['auth']->forgetGuards();
        $teacherToken = $this->authenticateAs('prof.martin@schoolattendance.test');
        $this->withToken($teacherToken)->getJson('/api/director/audit-logs')->assertStatus(403);
    }

    /**
     * 3. Test listing de toutes les réclamations de l'établissement (200)
     */
    public function test_director_can_list_and_view_all_complaints(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($directorToken)->getJson('/api/director/complaints');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Toutes les réclamations de l\'établissement récupérées avec succès.',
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
                        'director_decision',
                        'attendance_record',
                        'attachments',
                    ],
                ],
            ]);

        $this->assertGreaterThanOrEqual(1, $response->json('count'));

        $complaintId = $response->json('data.0.id');
        $resShow = $this->withToken($directorToken)->getJson("/api/director/complaints/{$complaintId}");
        $resShow->assertStatus(200)
            ->assertJson([
                'success' => true,
                'data' => [
                    'id' => $complaintId,
                ],
            ]);
    }

    /**
     * 4. Test prise de décision finale directoriale : ACCEPTEE (200)
     */
    public function test_director_can_accept_complaint_and_update_attendance(): void
    {
        $complaint = Complaint::where('status', 'EN_ATTENTE')->first();
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($directorToken)->putJson("/api/director/complaints/{$complaint->id}/decision", [
            'status' => 'ACCEPTEE',
            'director_decision' => 'Certificat médical officiel validé par la direction. Absence régularisée.',
        ]);

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Décision directoriale définitive enregistrée avec succès.',
                'data' => [
                    'id' => $complaint->id,
                    'status' => 'ACCEPTEE',
                    'director_decision' => 'Certificat médical officiel validé par la direction. Absence régularisée.',
                ],
            ]);

        // Vérifications en base
        $this->assertEquals('ACCEPTEE', $complaint->fresh()->status);
        $this->assertNotNull($complaint->fresh()->resolved_at);
        $this->assertEquals('JUSTIFIEE', $complaint->attendanceRecord->fresh()->justification_status);

        // Audit log
        $this->assertDatabaseHas('audit_logs', [
            'action' => 'DIRECTOR_DECISION_COMPLAINT',
            'entity_type' => 'Complaint',
            'entity_id' => $complaint->id,
        ]);
    }

    /**
     * 5. Test rejet d'une réclamation par la direction : REFUSEE (200)
     */
    public function test_director_can_refuse_complaint(): void
    {
        $complaint = Complaint::first();
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($directorToken)->putJson("/api/director/complaints/{$complaint->id}/decision", [
            'status' => 'REFUSEE',
            'director_decision' => 'Justificatif hors délai légal des 48h. Réclamation rejetée.',
        ]);

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'data' => [
                    'status' => 'REFUSEE',
                ],
            ]);

        $this->assertEquals('NON_JUSTIFIEE', $complaint->attendanceRecord->fresh()->justification_status);
    }

    /**
     * 6. Test téléchargement de pièce justificative par le directeur (200)
     */
    public function test_director_can_download_any_complaint_attachment(): void
    {
        Storage::fake('public');

        $complaint = Complaint::first();
        $fakePath = 'justifications/certificat_direction_test.pdf';
        Storage::disk('public')->put($fakePath, 'Document confidentiel école');

        $attachment = ComplaintAttachment::create([
            'complaint_id' => $complaint->id,
            'file_path' => $fakePath,
            'original_filename' => 'certificat_direction_test.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 1024,
        ]);

        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($directorToken)
            ->get("/api/director/complaints/{$complaint->id}/attachments/{$attachment->id}/download");

        $response->assertStatus(200);
    }

    /**
     * 7. Test consultation du journal d'audit et traçabilité (200)
     */
    public function test_director_can_fetch_audit_logs(): void
    {
        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($directorToken)->getJson('/api/director/audit-logs');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Journal d\'audit récupéré avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'count',
                'data' => [
                    '*' => [
                        'id',
                        'action',
                        'entity_type',
                        'entity_id',
                        'user',
                        'ip_address',
                        'created_at',
                    ],
                ],
            ]);

        $this->assertGreaterThanOrEqual(1, $response->json('count'));

        // Filtre par action
        $resFilter = $this->withToken($directorToken)->getJson('/api/director/audit-logs?action=SYSTEM_INIT_SEED');
        $resFilter->assertStatus(200);
        $this->assertGreaterThanOrEqual(1, $resFilter->json('count'));
    }
}
