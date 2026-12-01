<?php

namespace App\Services;

use App\Models\AttendanceRecord;
use App\Models\Enrollment;
use App\Models\SchoolClass;
use App\Models\Session;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\Exceptions\HttpResponseException;

class AttendanceReportService
{
    protected PdfReportGenerator $pdfGenerator;

    public function __construct(PdfReportGenerator $pdfGenerator)
    {
        $this->pdfGenerator = $pdfGenerator;
    }

    /**
     * Génère les données structurées du rapport d'assiduité avec calculs stricts.
     */
    public function generateReportData(array $filters, User $user): array
    {
        $classId = isset($filters['class_id']) ? (int)$filters['class_id'] : null;

        // 1. Contrôle d'autorisation et sélection de la classe
        if ($user->role === 'enseignant') {
            $teacher = $user->teacher;
            if (!$teacher) {
                throw new HttpResponseException(response()->json([
                    'success' => false,
                    'message' => 'Profil enseignant introuvable.',
                ], 403));
            }

            if (!$classId) {
                // Sélectionner la première classe affectée à l'enseignant
                $firstAssignment = $teacher->assignments()->first();
                if (!$firstAssignment) {
                    throw new HttpResponseException(response()->json([
                        'success' => false,
                        'message' => 'Vous n\'avez actuellement aucune classe affectée.',
                    ], 403));
                }
                $classId = $firstAssignment->class_id;
            } else {
                // Vérifier que l'enseignant intervient réellement dans cette classe
                $isAllowed = $teacher->assignments()->where('class_id', $classId)->exists();
                if (!$isAllowed) {
                    throw new HttpResponseException(response()->json([
                        'success' => false,
                        'message' => 'Accès refusé : vous n\'enseignez dans aucune matière pour cette classe.',
                    ], 403));
                }
            }
        } elseif ($user->role === 'directeur') {
            if (!$classId) {
                $firstClass = SchoolClass::orderBy('id')->first();
                $classId = $firstClass ? $firstClass->id : 1;
            }
        } else {
            throw new HttpResponseException(response()->json([
                'success' => false,
                'message' => 'Rôle non autorisé pour l\'export des rapports.',
            ], 403));
        }

        $schoolClass = SchoolClass::find($classId);
        if (!$schoolClass) {
            throw new HttpResponseException(response()->json([
                'success' => false,
                'message' => 'Classe introuvable.',
            ], 404));
        }

        // 2. Requête des séances selon les filtres
        $sessionsQuery = Session::whereHas('assignment', function ($q) use ($classId, $user) {
            $q->where('class_id', $classId);
            // Si l'utilisateur est enseignant, on peut restreindre à ses cours s'il le souhaite ou l'ensemble
            if ($user->role === 'enseignant' && $user->teacher) {
                $q->where('teacher_id', $user->teacher->id);
            }
        });

        // Filtre par session unique
        if (!empty($filters['session_id'])) {
            $sessionsQuery->where('id', (int)$filters['session_id']);
        }

        // Filtre par mois (YYYY-MM)
        if (!empty($filters['month'])) {
            $parts = explode('-', $filters['month']);
            if (count($parts) === 2) {
                $sessionsQuery->whereYear('session_date', (int)$parts[0])
                    ->whereMonth('session_date', (int)$parts[1]);
            }
        }

        // Filtre par période (start_date / end_date)
        if (!empty($filters['start_date'])) {
            $sessionsQuery->whereDate('session_date', '>=', $filters['start_date']);
        }
        if (!empty($filters['end_date'])) {
            $sessionsQuery->whereDate('session_date', '<=', $filters['end_date']);
        }

        $sessions = $sessionsQuery->with(['assignment.subject'])->get();
        $sessionIds = $sessions->pluck('id')->toArray();
        $totalSessionsCount = $sessions->count();

        // 3. Récupération des étudiants inscrits actifs dans la classe
        $enrollments = Enrollment::where('class_id', $classId)
            ->where('status', 'ACTIF')
            ->with(['student.user'])
            ->get();

        // 4. Récupération des enregistrements de présence sur les séances sélectionnées
        $records = AttendanceRecord::whereIn('session_id', $sessionIds)->get();

        $studentsData = [];
        $totalClassPresents = 0;
        $totalClassAbsences = 0;
        $totalClassLates = 0;
        $totalClassRecords = 0;

        foreach ($enrollments as $enrollment) {
            $student = $enrollment->student;
            if (!$student) continue;

            $stRecords = $records->where('student_id', $student->id);
            $presents = $stRecords->where('status', 'PRESENT')->count();
            $absences = $stRecords->where('status', 'ABSENT')->count();
            $lates = $stRecords->where('status', 'RETARD')->count();
            $stTotal = $stRecords->count();

            // Le taux d'assiduité est basé sur les présences par rapport aux enregistrements totaux
            $rate = $stTotal > 0 ? round(($presents / $stTotal) * 100, 1) : 100.0;

            if ($rate >= 90) {
                $appreciation = 'Excellent';
            } elseif ($rate >= 75) {
                $appreciation = 'Satisfaisant';
            } elseif ($rate >= 60) {
                $appreciation = 'À surveiller';
            } else {
                $appreciation = 'Critique';
            }

            $studentsData[] = [
                'student_id' => $student->id,
                'student_number' => $student->student_number,
                'name' => $student->user?->name ?? 'Étudiant inconnu',
                'email' => $student->user?->email ?? '',
                'total_sessions' => $totalSessionsCount,
                'total_records' => $stTotal,
                'presents' => $presents,
                'absences' => $absences,
                'lates' => $lates,
                'attendance_rate' => $rate,
                'appreciation' => $appreciation,
            ];

            $totalClassPresents += $presents;
            $totalClassAbsences += $absences;
            $totalClassLates += $lates;
            $totalClassRecords += $stTotal;
        }

        // Taux global de la classe
        $globalRate = $totalClassRecords > 0 ? round(($totalClassPresents / $totalClassRecords) * 100, 1) : 100.0;

        // Libellé de la période
        $periodLabel = 'Toute l\'année académique';
        if (!empty($filters['month'])) {
            $carbon = Carbon::createFromFormat('Y-m', $filters['month']);
            $periodLabel = 'Mois de ' . $carbon->translatedFormat('F Y');
        } elseif (!empty($filters['start_date']) && !empty($filters['end_date'])) {
            $periodLabel = "Du {$filters['start_date']} au {$filters['end_date']}";
        } elseif (!empty($filters['session_id']) && $sessions->isNotEmpty()) {
            $first = $sessions->first();
            $periodLabel = "Séance du " . $first->session_date->format('d/m/Y') . " ({$first->start_time} - {$first->end_time})";
        }

        return [
            'school_name' => 'School Attendance — Campus Universitaire',
            'generated_at' => now()->toISOString(),
            'generated_at_formatted' => now()->format('d/m/Y à H:i'),
            'generated_by' => $user->name . ' (' . ucfirst($user->role) . ')',
            'period_label' => $periodLabel,
            'class' => [
                'id' => $schoolClass->id,
                'name' => $schoolClass->name,
                'level' => $schoolClass->level,
                'academic_year' => $schoolClass->academic_year,
            ],
            'summary' => [
                'total_students' => count($studentsData),
                'total_sessions' => $totalSessionsCount,
                'total_records' => $totalClassRecords,
                'total_presents' => $totalClassPresents,
                'total_absences' => $totalClassAbsences,
                'total_lates' => $totalClassLates,
                'global_attendance_rate' => $globalRate,
            ],
            'students' => $studentsData,
        ];
    }

    /**
     * Génère le rapport au format PDF.
     */
    public function exportPdf(array $reportData): string
    {
        return $this->pdfGenerator->generate($reportData);
    }

    /**
     * Génère le rapport au format Excel (Spreadsheet XML 2003 compatible Microsoft Excel natif).
     */
    public function exportExcel(array $reportData): string
    {
        $school = htmlspecialchars($reportData['school_name'] ?? 'School Attendance', ENT_XML1);
        $className = htmlspecialchars($reportData['class']['name'] ?? '', ENT_XML1);
        $level = htmlspecialchars($reportData['class']['level'] ?? '', ENT_XML1);
        $academicYear = htmlspecialchars($reportData['class']['academic_year'] ?? '', ENT_XML1);
        $period = htmlspecialchars($reportData['period_label'] ?? '', ENT_XML1);
        $generatedAt = htmlspecialchars($reportData['generated_at_formatted'] ?? date('d/m/Y H:i'), ENT_XML1);
        $generatedBy = htmlspecialchars($reportData['generated_by'] ?? '', ENT_XML1);

        $totalStudents = $reportData['summary']['total_students'] ?? 0;
        $totalSessions = $reportData['summary']['total_sessions'] ?? 0;
        $globalRate = $reportData['summary']['global_attendance_rate'] ?? 0;
        $totalPresents = $reportData['summary']['total_presents'] ?? 0;
        $totalAbsences = $reportData['summary']['total_absences'] ?? 0;
        $totalLates = $reportData['summary']['total_lates'] ?? 0;

        $rowsXml = '';

        // Ligne d'en-tête du tableau
        $rowsXml .= '<Row ss:StyleID="HeaderRow">
            <Cell><Data ss:Type="String">Matricule</Data></Cell>
            <Cell><Data ss:Type="String">Nom et Prénom</Data></Cell>
            <Cell><Data ss:Type="String">Email</Data></Cell>
            <Cell><Data ss:Type="String">Séances Prévues</Data></Cell>
            <Cell><Data ss:Type="String">Présences</Data></Cell>
            <Cell><Data ss:Type="String">Absences</Data></Cell>
            <Cell><Data ss:Type="String">Retards</Data></Cell>
            <Cell><Data ss:Type="String">Taux d\'Assiduité (%)</Data></Cell>
            <Cell><Data ss:Type="String">Appréciation</Data></Cell>
        </Row>';

        foreach ($reportData['students'] as $st) {
            $num = htmlspecialchars($st['student_number'], ENT_XML1);
            $name = htmlspecialchars($st['name'], ENT_XML1);
            $email = htmlspecialchars($st['email'], ENT_XML1);
            $ses = (int)$st['total_sessions'];
            $pres = (int)$st['presents'];
            $abs = (int)$st['absences'];
            $lat = (int)$st['lates'];
            $rate = (float)$st['attendance_rate'];
            $app = htmlspecialchars($st['appreciation'], ENT_XML1);

            $rateStyle = $rate >= 80 ? 'RateGood' : ($rate >= 60 ? 'RateWarning' : 'RateDanger');

            $rowsXml .= "<Row>
                <Cell ss:StyleID=\"DataCell\"><Data ss:Type=\"String\">{$num}</Data></Cell>
                <Cell ss:StyleID=\"DataCellBold\"><Data ss:Type=\"String\">{$name}</Data></Cell>
                <Cell ss:StyleID=\"DataCell\"><Data ss:Type=\"String\">{$email}</Data></Cell>
                <Cell ss:StyleID=\"DataCellCenter\"><Data ss:Type=\"Number\">{$ses}</Data></Cell>
                <Cell ss:StyleID=\"DataCellPresent\"><Data ss:Type=\"Number\">{$pres}</Data></Cell>
                <Cell ss:StyleID=\"DataCellAbsent\"><Data ss:Type=\"Number\">{$abs}</Data></Cell>
                <Cell ss:StyleID=\"DataCellLate\"><Data ss:Type=\"Number\">{$lat}</Data></Cell>
                <Cell ss:StyleID=\"{$rateStyle}\"><Data ss:Type=\"Number\">{$rate}</Data></Cell>
                <Cell ss:StyleID=\"DataCell\"><Data ss:Type=\"String\">{$app}</Data></Cell>
            </Row>";
        }

        return <<<XML
<?xml version="1.0" encoding="UTF-8"?>
<?mso-application progid="Excel.Sheet"?>
<Workbook xmlns="urn:schemas-microsoft-com:office:spreadsheet"
 xmlns:o="urn:schemas-microsoft-com:office:office"
 xmlns:x="urn:schemas-microsoft-com:office:excel"
 xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet">
 <Styles>
  <Style ss:ID="Default" ss:Name="Normal">
   <Alignment ss:Vertical="Center"/>
   <Font ss:FontName="Calibri" ss:Size="11" ss:Color="#000000"/>
  </Style>
  <Style ss:ID="TitleStyle">
   <Font ss:FontName="Calibri" ss:Size="16" ss:Bold="1" ss:Color="#1E3A8A"/>
  </Style>
  <Style ss:ID="SubTitleStyle">
   <Font ss:FontName="Calibri" ss:Size="11" ss:Italic="1" ss:Color="#64748B"/>
  </Style>
  <Style ss:ID="MetaLabel">
   <Font ss:FontName="Calibri" ss:Size="10" ss:Bold="1" ss:Color="#475569"/>
  </Style>
  <Style ss:ID="MetaValue">
   <Font ss:FontName="Calibri" ss:Size="10" ss:Color="#0F172A"/>
  </Style>
  <Style ss:ID="HeaderRow">
   <Interior ss:Color="#1E3A8A" ss:Pattern="Solid"/>
   <Font ss:FontName="Calibri" ss:Size="11" ss:Bold="1" ss:Color="#FFFFFF"/>
   <Alignment ss:Horizontal="Center" ss:Vertical="Center"/>
   <Borders>
    <Border ss:Position="Bottom" ss:LineStyle="Continuous" ss:Weight="1" ss:Color="#0F172A"/>
   </Borders>
  </Style>
  <Style ss:ID="DataCell">
   <Borders>
    <Border ss:Position="Bottom" ss:LineStyle="Continuous" ss:Weight="1" ss:Color="#E2E8F0"/>
   </Borders>
  </Style>
  <Style ss:ID="DataCellBold">
   <Font ss:FontName="Calibri" ss:Size="11" ss:Bold="1" ss:Color="#0F172A"/>
   <Borders>
    <Border ss:Position="Bottom" ss:LineStyle="Continuous" ss:Weight="1" ss:Color="#E2E8F0"/>
   </Borders>
  </Style>
  <Style ss:ID="DataCellCenter">
   <Alignment ss:Horizontal="Center"/>
   <Borders>
    <Border ss:Position="Bottom" ss:LineStyle="Continuous" ss:Weight="1" ss:Color="#E2E8F0"/>
   </Borders>
  </Style>
  <Style ss:ID="DataCellPresent">
   <Alignment ss:Horizontal="Center"/>
   <Font ss:FontName="Calibri" ss:Size="11" ss:Bold="1" ss:Color="#16A34A"/>
   <Borders>
    <Border ss:Position="Bottom" ss:LineStyle="Continuous" ss:Weight="1" ss:Color="#E2E8F0"/>
   </Borders>
  </Style>
  <Style ss:ID="DataCellAbsent">
   <Alignment ss:Horizontal="Center"/>
   <Font ss:FontName="Calibri" ss:Size="11" ss:Bold="1" ss:Color="#DC2626"/>
   <Borders>
    <Border ss:Position="Bottom" ss:LineStyle="Continuous" ss:Weight="1" ss:Color="#E2E8F0"/>
   </Borders>
  </Style>
  <Style ss:ID="DataCellLate">
   <Alignment ss:Horizontal="Center"/>
   <Font ss:FontName="Calibri" ss:Size="11" ss:Bold="1" ss:Color="#D97706"/>
   <Borders>
    <Border ss:Position="Bottom" ss:LineStyle="Continuous" ss:Weight="1" ss:Color="#E2E8F0"/>
   </Borders>
  </Style>
  <Style ss:ID="RateGood">
   <Alignment ss:Horizontal="Center"/>
   <Interior ss:Color="#DCFCE7" ss:Pattern="Solid"/>
   <Font ss:FontName="Calibri" ss:Size="11" ss:Bold="1" ss:Color="#15803D"/>
   <Borders>
    <Border ss:Position="Bottom" ss:LineStyle="Continuous" ss:Weight="1" ss:Color="#E2E8F0"/>
   </Borders>
  </Style>
  <Style ss:ID="RateWarning">
   <Alignment ss:Horizontal="Center"/>
   <Interior ss:Color="#FEF3C7" ss:Pattern="Solid"/>
   <Font ss:FontName="Calibri" ss:Size="11" ss:Bold="1" ss:Color="#B45309"/>
   <Borders>
    <Border ss:Position="Bottom" ss:LineStyle="Continuous" ss:Weight="1" ss:Color="#E2E8F0"/>
   </Borders>
  </Style>
  <Style ss:ID="RateDanger">
   <Alignment ss:Horizontal="Center"/>
   <Interior ss:Color="#FEE2E2" ss:Pattern="Solid"/>
   <Font ss:FontName="Calibri" ss:Size="11" ss:Bold="1" ss:Color="#B91C1C"/>
   <Borders>
    <Border ss:Position="Bottom" ss:LineStyle="Continuous" ss:Weight="1" ss:Color="#E2E8F0"/>
   </Borders>
  </Style>
 </Styles>
 <Worksheet ss:Name="Assiduite">
  <Table ss:DefaultRowHeight="20">
   <Column ss:Width="90"/>
   <Column ss:Width="170"/>
   <Column ss:Width="180"/>
   <Column ss:Width="100"/>
   <Column ss:Width="80"/>
   <Column ss:Width="80"/>
   <Column ss:Width="80"/>
   <Column ss:Width="130"/>
   <Column ss:Width="110"/>

   <Row ss:Height="25">
    <Cell ss:StyleID="TitleStyle"><Data ss:Type="String">{$school}</Data></Cell>
   </Row>
   <Row ss:Height="18">
    <Cell ss:StyleID="SubTitleStyle"><Data ss:Type="String">RAPPORT D'ASSIDUITE ET DE PRESENCE</Data></Cell>
   </Row>
   <Row><Cell/></Row>

   <Row>
    <Cell ss:StyleID="MetaLabel"><Data ss:Type="String">Classe :</Data></Cell>
    <Cell ss:StyleID="MetaValue"><Data ss:Type="String">{$className} ({$level})</Data></Cell>
    <Cell ss:StyleID="MetaLabel"><Data ss:Type="String">Effectif :</Data></Cell>
    <Cell ss:StyleID="MetaValue"><Data ss:Type="Number">{$totalStudents}</Data></Cell>
   </Row>
   <Row>
    <Cell ss:StyleID="MetaLabel"><Data ss:Type="String">Année :</Data></Cell>
    <Cell ss:StyleID="MetaValue"><Data ss:Type="String">{$academicYear}</Data></Cell>
    <Cell ss:StyleID="MetaLabel"><Data ss:Type="String">Séances :</Data></Cell>
    <Cell ss:StyleID="MetaValue"><Data ss:Type="Number">{$totalSessions}</Data></Cell>
   </Row>
   <Row>
    <Cell ss:StyleID="MetaLabel"><Data ss:Type="String">Période :</Data></Cell>
    <Cell ss:StyleID="MetaValue"><Data ss:Type="String">{$period}</Data></Cell>
    <Cell ss:StyleID="MetaLabel"><Data ss:Type="String">Taux Global :</Data></Cell>
    <Cell ss:StyleID="MetaValue"><Data ss:Type="String">{$globalRate}%</Data></Cell>
   </Row>
   <Row>
    <Cell ss:StyleID="MetaLabel"><Data ss:Type="String">Généré le :</Data></Cell>
    <Cell ss:StyleID="MetaValue"><Data ss:Type="String">{$generatedAt}</Data></Cell>
    <Cell ss:StyleID="MetaLabel"><Data ss:Type="String">Éditeur :</Data></Cell>
    <Cell ss:StyleID="MetaValue"><Data ss:Type="String">{$generatedBy}</Data></Cell>
   </Row>
   <Row><Cell/></Row>

   {$rowsXml}
  </Table>
 </Worksheet>
</Workbook>
XML;
    }

    /**
     * Génère le rapport au format CSV standard avec BOM UTF-8 (compatible Excel).
     */
    public function exportCsv(array $reportData): string
    {
        $handle = fopen('php://memory', 'r+');

        // BOM UTF-8 pour ouverture correcte dans Excel avec caractères accentués
        fputs($handle, "\xEF\xBB\xBF");

        // En-tête
        fputcsv($handle, [$reportData['school_name'] ?? 'School Attendance'], ';');
        fputcsv($handle, ["RAPPORT D'ASSIDUITE ET DE PRESENCE"], ';');
        fputcsv($handle, ["Classe: " . ($reportData['class']['name'] ?? '') . " (" . ($reportData['class']['level'] ?? '') . ")", "Annee: " . ($reportData['class']['academic_year'] ?? '')], ';');
        fputcsv($handle, ["Periode: " . ($reportData['period_label'] ?? ''), "Taux Global: " . ($reportData['summary']['global_attendance_rate'] ?? 0) . "%"], ';');
        fputcsv($handle, ["Edite le: " . ($reportData['generated_at_formatted'] ?? ''), "Par: " . ($reportData['generated_by'] ?? '')], ';');
        fputcsv($handle, [], ';');

        // Colonnes
        fputcsv($handle, [
            'Matricule',
            'Nom et Prenom',
            'Email',
            'Seances Prevues',
            'Presences',
            'Absences',
            'Retards',
            'Taux Assiduite (%)',
            'Appreciation'
        ], ';');

        foreach ($reportData['students'] as $st) {
            fputcsv($handle, [
                $st['student_number'],
                $st['name'],
                $st['email'],
                $st['total_sessions'],
                $st['presents'],
                $st['absences'],
                $st['lates'],
                $st['attendance_rate'],
                $st['appreciation'],
            ], ';');
        }

        rewind($handle);
        $csv = stream_get_contents($handle);
        fclose($handle);

        return $csv;
    }
}
