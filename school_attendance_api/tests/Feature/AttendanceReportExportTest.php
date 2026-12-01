<?php

namespace Tests\Feature;

use App\Models\SchoolClass;
use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Tests\TestCase;

class AttendanceReportExportTest extends TestCase
{
    use DatabaseTransactions;

    /**
     * Authentifie un utilisateur via son email et retourne son Bearer token.
     */
    protected function authenticateAs(string $email): string
    {
        $response = $this->postJson('/api/auth/login', [
            'email' => $email,
            'password' => 'password',
        ]);

        $response->assertStatus(200);
        return $response->json('data.token');
    }

    /**
     * 1. Les routes de rapports nécessitent une authentification
     */
    public function test_reports_require_authentication(): void
    {
        $resDirector = $this->getJson('/api/director/reports/attendance');
        $resDirector->assertStatus(401);

        $resTeacher = $this->getJson('/api/teacher/reports/attendance');
        $resTeacher->assertStatus(401);
    }

    /**
     * 2. Les étudiants sont interdits d'accès aux rapports
     */
    public function test_student_cannot_access_reports(): void
    {
        $studentToken = $this->authenticateAs('yasmine@schoolattendance.test');

        $this->withToken($studentToken)->getJson('/api/director/reports/attendance')
            ->assertStatus(403);

        $this->withToken($studentToken)->getJson('/api/teacher/reports/attendance')
            ->assertStatus(403);
    }

    /**
     * 3. Le Directeur peut prévisualiser les données du rapport pour une classe
     */
    public function test_director_can_preview_report(): void
    {
        $token = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($token)->getJson('/api/director/reports/attendance?class_id=1');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'message' => 'Données du rapport d\'assiduité générées avec succès.',
            ])
            ->assertJsonStructure([
                'success',
                'data' => [
                    'school_name',
                    'generated_at',
                    'period_label',
                    'class' => ['id', 'name', 'level', 'academic_year'],
                    'summary' => [
                        'total_students',
                        'total_sessions',
                        'total_records',
                        'total_presents',
                        'total_absences',
                        'total_lates',
                        'global_attendance_rate',
                    ],
                    'students' => [
                        '*' => [
                            'student_id',
                            'student_number',
                            'name',
                            'email',
                            'total_sessions',
                            'presents',
                            'absences',
                            'lates',
                            'attendance_rate',
                            'appreciation',
                        ],
                    ],
                ],
            ]);

        $this->assertEquals('L3 Informatique', $response->json('data.class.name'));
        $this->assertGreaterThanOrEqual(1, $response->json('data.summary.total_students'));
    }

    /**
     * 4. Le Directeur peut exporter le rapport au format PDF
     */
    public function test_director_can_export_pdf(): void
    {
        $token = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($token)->get('/api/director/reports/attendance/export?class_id=1&format=pdf');

        $response->assertStatus(200);
        $response->assertHeader('Content-Type', 'application/pdf');
        $this->assertStringContainsString('attachment; filename=', $response->headers->get('Content-Disposition'));

        // Vérifier que le contenu est un PDF 1.4 valide
        $content = $response->getContent();
        $this->assertStringStartsWith('%PDF-1.4', $content);
        $this->assertStringContainsString('%%EOF', $content);
    }

    /**
     * 5. Le Directeur peut exporter le rapport au format Excel (Spreadsheet XML)
     */
    public function test_director_can_export_excel(): void
    {
        $token = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($token)->get('/api/director/reports/attendance/export?class_id=1&format=excel');

        $response->assertStatus(200);
        $this->assertStringContainsString('application/vnd.ms-excel', $response->headers->get('Content-Type'));
        $this->assertStringContainsString('.xls', $response->headers->get('Content-Disposition'));

        $content = $response->getContent();
        $this->assertStringContainsString('<?xml version="1.0" encoding="UTF-8"?>', $content);
        $this->assertStringContainsString('<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet"', $content);
        $this->assertStringContainsString('RAPPORT D\'ASSIDUITE ET DE PRESENCE', $content);
        $this->assertStringContainsString('L3 Informatique', $content);
    }

    /**
     * 6. Le Directeur peut exporter le rapport au format CSV avec BOM UTF-8
     */
    public function test_director_can_export_csv(): void
    {
        $token = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($token)->get('/api/director/reports/attendance/export?class_id=1&format=csv');

        $response->assertStatus(200);
        $this->assertStringContainsString('text/csv', $response->headers->get('Content-Type'));
        $this->assertStringContainsString('.csv', $response->headers->get('Content-Disposition'));

        $content = $response->getContent();
        // Vérifie le BOM UTF-8
        $this->assertStringStartsWith("\xEF\xBB\xBF", $content);
        $this->assertStringContainsString('L3 Informatique', $content);
        $this->assertStringContainsString('Matricule;"Nom et Prenom"', $content);
    }

    /**
     * 7. Le Directeur peut filtrer par mois ou par période
     */
    public function test_director_can_filter_reports(): void
    {
        $token = $this->authenticateAs('directeur@schoolattendance.test');

        $response = $this->withToken($token)->getJson('/api/director/reports/attendance?class_id=1&month=2026-11');
        $response->assertStatus(200);
        $this->assertStringContainsString('novembre 2026', strtolower($response->json('data.period_label')));

        $resRange = $this->withToken($token)->getJson('/api/director/reports/attendance?class_id=1&start_date=2026-11-01&end_date=2026-11-30');
        $resRange->assertStatus(200);
        $this->assertStringContainsString('Du 2026-11-01 au 2026-11-30', $resRange->json('data.period_label'));
    }

    /**
     * 8. L'Enseignant peut exporter le rapport pour une classe affectée
     */
    public function test_teacher_can_export_assigned_class_report(): void
    {
        $token = $this->authenticateAs('prof.martin@schoolattendance.test');

        // Prof. Martin enseigne en classe 1 (L3 Informatique)
        $response = $this->withToken($token)->getJson('/api/teacher/reports/attendance?class_id=1');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
            ]);

        $this->assertEquals('L3 Informatique', $response->json('data.class.name'));

        // Export PDF
        $resPdf = $this->withToken($token)->get('/api/teacher/reports/attendance/export?class_id=1&format=pdf');
        $resPdf->assertStatus(200);
        $this->assertStringStartsWith('%PDF-1.4', $resPdf->getContent());
    }

    /**
     * 9. L'Enseignant ne peut pas exporter une classe qui ne lui est pas affectée (403 Forbidden)
     */
    public function test_teacher_cannot_export_unassigned_class(): void
    {
        $token = $this->authenticateAs('prof.martin@schoolattendance.test');

        // Créer une classe externe sans affectation
        $externalClass = SchoolClass::create([
            'name' => 'Master 2 Sécurité Réseaux',
            'level' => 'M2',
            'academic_year' => '2026-2027',
        ]);

        $response = $this->withToken($token)->getJson("/api/teacher/reports/attendance?class_id={$externalClass->id}");
        $response->assertStatus(403)
            ->assertJson([
                'success' => false,
                'message' => 'Accès refusé : vous n\'enseignez dans aucune matière pour cette classe.',
            ]);

        $resExport = $this->withToken($token)->get("/api/teacher/reports/attendance/export?class_id={$externalClass->id}&format=pdf");
        $resExport->assertStatus(403);
    }
}
