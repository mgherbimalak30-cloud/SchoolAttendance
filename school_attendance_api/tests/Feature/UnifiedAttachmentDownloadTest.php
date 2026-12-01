<?php

namespace Tests\Feature;

use App\Http\Resources\ComplaintResource;
use App\Models\Complaint;
use App\Models\ComplaintAttachment;
use App\Models\Session;
use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class UnifiedAttachmentDownloadTest extends TestCase
{
    use DatabaseTransactions;

    private function authenticateAs(string $email): string
    {
        $response = $this->postJson('/api/auth/login', [
            'email' => $email,
            'password' => 'password',
        ]);

        return $response->json('data.token');
    }

    /**
     * 1. Vérification que ComplaintResource génère le bon préfixe d'URL selon le rôle.
     */
    public function test_complaint_resource_generates_role_specific_download_url(): void
    {
        $complaint = Complaint::with('attachments')->first();
        $attachment = ComplaintAttachment::create([
            'complaint_id' => $complaint->id,
            'file_path' => 'justifications/sample.pdf',
            'original_filename' => 'sample.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 1024,
        ]);
        $complaint->load('attachments');

        // Cas Étudiant
        $studentUser = User::where('email', 'yasmine@schoolattendance.test')->first();
        $studentReq = Request::create('/api/student/complaints', 'GET');
        $studentReq->setUserResolver(fn () => $studentUser);
        $studentResource = (new ComplaintResource($complaint))->toArray($studentReq);
        $this->assertStringContainsString('/api/student/complaints/', $studentResource['attachments'][0]['download_url']);

        // Cas Enseignant
        $teacherUser = User::where('email', 'prof.martin@schoolattendance.test')->first();
        $teacherReq = Request::create('/api/teacher/complaints', 'GET');
        $teacherReq->setUserResolver(fn () => $teacherUser);
        $teacherResource = (new ComplaintResource($complaint))->toArray($teacherReq);
        $this->assertStringContainsString('/api/teacher/complaints/', $teacherResource['attachments'][0]['download_url']);

        // Cas Directeur
        $directorUser = User::where('email', 'directeur@schoolattendance.test')->first();
        $directorReq = Request::create('/api/director/complaints', 'GET');
        $directorReq->setUserResolver(fn () => $directorUser);
        $directorResource = (new ComplaintResource($complaint))->toArray($directorReq);
        $this->assertStringContainsString('/api/director/complaints/', $directorResource['attachments'][0]['download_url']);
    }

    /**
     * 2. Test téléchargement unifié pour l'étudiant propriétaire et refus pour un tiers.
     */
    public function test_student_can_download_own_attachment_via_unified_route(): void
    {
        Storage::fake('public');
        $complaint = Complaint::first();
        $fakePath = 'justifications/unified_student_test.pdf';
        Storage::disk('public')->put($fakePath, '%PDF-1.4 Fake PDF Content');

        $attachment = ComplaintAttachment::create([
            'complaint_id' => $complaint->id,
            'file_path' => $fakePath,
            'original_filename' => 'unified_student_test.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 1024,
        ]);

        $yasmineToken = $this->authenticateAs('yasmine@schoolattendance.test');

        // Yasmine (propriétaire) télécharge avec succès
        $response = $this->withToken($yasmineToken)
            ->get("/api/complaints/{$complaint->id}/attachments/{$attachment->id}/download");
        $response->assertStatus(200);

        // Karim (autre étudiant) tente de télécharger -> 403
        $this->app['auth']->forgetGuards();
        $karimToken = $this->authenticateAs('karim@schoolattendance.test');
        $resForbidden = $this->withToken($karimToken)
            ->getJson("/api/complaints/{$complaint->id}/attachments/{$attachment->id}/download");
        $resForbidden->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous ne pouvez pas accéder aux pièces jointes de cette réclamation.',
            ]);
    }

    /**
     * 3. Test téléchargement unifié pour l'enseignant responsable et refus pour un collègue.
     */
    public function test_teacher_can_download_relevant_attachment_via_unified_route(): void
    {
        Storage::fake('public');
        $complaint = Complaint::first();
        $fakePath = 'justifications/unified_teacher_test.pdf';
        Storage::disk('public')->put($fakePath, '%PDF-1.4 Fake PDF Content');

        $attachment = ComplaintAttachment::create([
            'complaint_id' => $complaint->id,
            'file_path' => $fakePath,
            'original_filename' => 'unified_teacher_test.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 1024,
        ]);

        // Prof. Martin (enseignant responsable du cours de la réclamation)
        $martinToken = $this->authenticateAs('prof.martin@schoolattendance.test');
        $response = $this->withToken($martinToken)
            ->get("/api/complaints/{$complaint->id}/attachments/{$attachment->id}/download");
        $response->assertStatus(200);

        // Prof. Dupont (autre enseignant non responsable de cette séance) -> 403
        $this->app['auth']->forgetGuards();
        $dupontToken = $this->authenticateAs('prof.dupont@schoolattendance.test');
        $resForbidden = $this->withToken($dupontToken)
            ->getJson("/api/complaints/{$complaint->id}/attachments/{$attachment->id}/download");
        $resForbidden->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de ce cours.',
            ]);
    }

    /**
     * 4. Test téléchargement unifié par le directeur (supervision globale).
     */
    public function test_director_can_download_any_attachment_via_unified_route(): void
    {
        Storage::fake('public');
        $complaint = Complaint::first();
        $fakePath = 'justifications/unified_director_test.pdf';
        Storage::disk('public')->put($fakePath, '%PDF-1.4 Fake PDF Content');

        $attachment = ComplaintAttachment::create([
            'complaint_id' => $complaint->id,
            'file_path' => $fakePath,
            'original_filename' => 'unified_director_test.pdf',
            'mime_type' => 'application/pdf',
            'file_size' => 1024,
        ]);

        $directorToken = $this->authenticateAs('directeur@schoolattendance.test');
        $response = $this->withToken($directorToken)
            ->get("/api/complaints/{$complaint->id}/attachments/{$attachment->id}/download");
        $response->assertStatus(200);
    }

    /**
     * 5. Test rejet des requêtes non authentifiées (401).
     */
    public function test_unauthenticated_request_is_rejected(): void
    {
        $response = $this->getJson('/api/complaints/1/attachments/1/download');
        $response->assertStatus(401);
    }
}
