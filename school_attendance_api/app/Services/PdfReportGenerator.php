<?php

namespace App\Services;

/**
 * Générateur de documents PDF natif en pur PHP (spécification PDF 1.4).
 * Ne dépend d'aucune bibliothèque externe (0 dépendance composer).
 * Produit des fichiers PDF universellement compatibles (Adobe, Chrome, Edge, Aperçu macOS).
 */
class PdfReportGenerator
{
    protected array $objects = [];
    protected int $pageCount = 0;
    protected string $buffer = '';
    protected float $pageWidth = 595.28;  // A4 portrait (points)
    protected float $pageHeight = 841.89;

    public function generate(array $data): string
    {
        $this->objects = [];
        $this->pageCount = 1;

        // Préparer le contenu visuel du PDF
        $stream = $this->buildContentStream($data);
        $streamLength = strlen($stream);

        // Objet 1 : Catalog
        $this->objects[1] = "<< /Type /Catalog /Pages 2 0 R >>";

        // Objet 2 : Pages
        $this->objects[2] = "<< /Type /Pages /Kids [3 0 R] /Count 1 >>";

        // Objet 3 : Page
        $this->objects[3] = "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {$this->pageWidth} {$this->pageHeight}] /Contents 4 0 R /Resources << /Font << /F1 5 0 R /F2 6 0 R >> /ProcSet [/PDF /Text /ImageC] >> >>";

        // Objet 4 : Stream de contenu
        $this->objects[4] = "<< /Length {$streamLength} >>\nstream\n{$stream}\nendstream";

        // Objet 5 : Police normale (Helvetica)
        $this->objects[5] = "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>";

        // Objet 6 : Police grasse (Helvetica-Bold)
        $this->objects[6] = "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>";

        // Assemblage du fichier PDF
        $out = "%PDF-1.4\n%\xE2\xE3\xCF\xD3\n";
        $offsets = [];

        for ($i = 1; $i <= count($this->objects); $i++) {
            $offsets[$i] = strlen($out);
            $out .= "{$i} 0 obj\n{$this->objects[$i]}\nendobj\n";
        }

        $xrefOffset = strlen($out);
        $totalObjs = count($this->objects) + 1;
        $out .= "xref\n0 {$totalObjs}\n";
        $out .= "0000000000 65535 f \n";

        for ($i = 1; $i <= count($this->objects); $i++) {
            $out .= sprintf("%010d 00000 n \n", $offsets[$i]);
        }

        $out .= "trailer\n<< /Size {$totalObjs} /Root 1 0 R >>\n";
        $out .= "startxref\n{$xrefOffset}\n%%EOF";

        return $out;
    }

    protected function escape(string $text): string
    {
        // Encodage standard WinAnsi / ISO-8859-1 pour Type1
        $text = iconv('UTF-8', 'windows-1252//TRANSLIT', $text) ?: $text;
        return str_replace(['\\', '(', ')'], ['\\\\', '\\(', '\\)'], $text);
    }

    protected function buildContentStream(array $data): string
    {
        $ops = [];

        // 1. Bandeau supérieur bleu institutionnel (#1E3A8A)
        $ops[] = "0.118 0.227 0.541 rg"; // #1E3A8A
        $ops[] = "0 770 595.28 72 re f";

        // Titre dans le bandeau
        $ops[] = "BT /F2 18 Tf 1 1 1 rg 30 812 Td (" . $this->escape($data['school_name'] ?? 'School Attendance') . ") Tj ET";
        $ops[] = "BT /F1 11 Tf 0.85 0.90 1.0 rg 30 792 Td (" . $this->escape("RAPPORT OFFICIEL D'ASSIDUITE ET DE PRESENCE") . ") Tj ET";

        // Date de génération à droite
        $genDate = $data['generated_at_formatted'] ?? date('d/m/Y H:i');
        $ops[] = "BT /F1 9 Tf 0.85 0.90 1.0 rg 430 812 Td (" . $this->escape("Date : " . $genDate) . ") Tj ET";
        $ops[] = "BT /F1 9 Tf 0.85 0.90 1.0 rg 430 798 Td (" . $this->escape("Editeur : " . ($data['generated_by'] ?? 'Administration')) . ") Tj ET";

        // 2. Encadré Métadonnées de la classe & période
        $ops[] = "0.96 0.97 0.98 rg 30 690 535 65 re f";
        $ops[] = "0.80 0.84 0.88 RG 1 w 30 690 535 65 re S";

        $className = $data['class']['name'] ?? 'Classe non specifiee';
        $level = $data['class']['level'] ?? '';
        $year = $data['class']['academic_year'] ?? '';
        $period = $data['period_label'] ?? 'Periode globale';

        $ops[] = "BT /F2 12 Tf 0.12 0.23 0.54 rg 45 735 Td (" . $this->escape("Classe : {$className} ({$level})") . ") Tj ET";
        $ops[] = "BT /F1 10 Tf 0.20 0.25 0.30 rg 45 718 Td (" . $this->escape("Annee academique : {$year}") . ") Tj ET";
        $ops[] = "BT /F1 10 Tf 0.20 0.25 0.30 rg 45 702 Td (" . $this->escape("Periode couverte : {$period}") . ") Tj ET";

        // KPIs en résumé à droite dans l'encadré
        $totalStudents = $data['summary']['total_students'] ?? 0;
        $totalSessions = $data['summary']['total_sessions'] ?? 0;
        $globalRate = $data['summary']['global_attendance_rate'] ?? 0;

        $ops[] = "BT /F2 11 Tf 0.12 0.23 0.54 rg 360 735 Td (" . $this->escape("Effectif : {$totalStudents} etudiant(s)") . ") Tj ET";
        $ops[] = "BT /F1 10 Tf 0.20 0.25 0.30 rg 360 718 Td (" . $this->escape("Seances dispensees : {$totalSessions}") . ") Tj ET";
        $ops[] = "BT /F2 11 Tf 0.06 0.60 0.35 rg 360 702 Td (" . $this->escape("Taux global d'assiduite : {$globalRate}%") . ") Tj ET";

        // 3. Titre de la section
        $ops[] = "BT /F2 13 Tf 0.10 0.15 0.20 rg 30 660 Td (" . $this->escape("Etat d'assiduite detaille par etudiant") . ") Tj ET";

        // 4. En-tête du tableau
        $y = 635.0;
        $ops[] = "0.15 0.25 0.45 rg 30 {$y} 535 22 re f"; // Fond bleu en-tête

        $ops[] = "BT /F2 9 Tf 1 1 1 rg 38 " . ($y + 7) . " Td (MATRICULE) Tj ET";
        $ops[] = "BT /F2 9 Tf 1 1 1 rg 125 " . ($y + 7) . " Td (NOM ET PRENOM) Tj ET";
        $ops[] = "BT /F2 9 Tf 1 1 1 rg 290 " . ($y + 7) . " Td (SEANCES) Tj ET";
        $ops[] = "BT /F2 9 Tf 1 1 1 rg 345 " . ($y + 7) . " Td (PRESENCES) Tj ET";
        $ops[] = "BT /F2 9 Tf 1 1 1 rg 405 " . ($y + 7) . " Td (ABSENCES) Tj ET";
        $ops[] = "BT /F2 9 Tf 1 1 1 rg 460 " . ($y + 7) . " Td (RETARDS) Tj ET";
        $ops[] = "BT /F2 9 Tf 1 1 1 rg 515 " . ($y + 7) . " Td (TAUX) Tj ET";

        // Lignes du tableau
        $students = $data['students'] ?? [];
        $rowHeight = 20.0;
        $y -= $rowHeight;

        $rowIndex = 0;
        foreach ($students as $st) {
            if ($y < 70) break; // Limite de page

            // Alternance de couleur de ligne (#F8FAFC / #FFFFFF)
            if ($rowIndex % 2 == 0) {
                $ops[] = "0.96 0.98 1.0 rg 30 {$y} 535 {$rowHeight} re f";
            }
            $ops[] = "0.90 0.92 0.94 RG 0.5 w 30 {$y} 535 {$rowHeight} re S";

            $mat = $this->escape($st['student_number'] ?? '');
            $name = $this->escape($st['name'] ?? '');
            $seances = (string)($st['total_sessions'] ?? $totalSessions);
            $presents = (string)($st['presents'] ?? 0);
            $absences = (string)($st['absences'] ?? 0);
            $lates = (string)($st['lates'] ?? 0);
            $rate = ($st['attendance_rate'] ?? 0) . "%";

            $textY = $y + 6;

            $ops[] = "BT /F1 8.5 Tf 0.25 0.30 0.35 rg 38 {$textY} Td ({$mat}) Tj ET";
            $ops[] = "BT /F2 8.5 Tf 0.10 0.15 0.20 rg 125 {$textY} Td ({$name}) Tj ET";
            $ops[] = "BT /F1 8.5 Tf 0.30 0.35 0.40 rg 305 {$textY} Td ({$seances}) Tj ET";
            $ops[] = "BT /F1 8.5 Tf 0.05 0.55 0.25 rg 365 {$textY} Td ({$presents}) Tj ET";
            $ops[] = "BT /F1 8.5 Tf 0.80 0.15 0.15 rg 420 {$textY} Td ({$absences}) Tj ET";
            $ops[] = "BT /F1 8.5 Tf 0.85 0.55 0.10 rg 475 {$textY} Td ({$lates}) Tj ET";

            // Couleur du taux : vert si >= 80%, orange si >= 60%, rouge sinon
            $rateVal = (float)($st['attendance_rate'] ?? 0);
            if ($rateVal >= 80) {
                $ops[] = "BT /F2 8.5 Tf 0.05 0.55 0.25 rg 515 {$textY} Td ({$rate}) Tj ET";
            } elseif ($rateVal >= 60) {
                $ops[] = "BT /F2 8.5 Tf 0.85 0.55 0.10 rg 515 {$textY} Td ({$rate}) Tj ET";
            } else {
                $ops[] = "BT /F2 8.5 Tf 0.80 0.15 0.15 rg 515 {$textY} Td ({$rate}) Tj ET";
            }

            $y -= $rowHeight;
            $rowIndex++;
        }

        // Si aucun étudiant
        if (empty($students)) {
            $ops[] = "0.96 0.98 1.0 rg 30 {$y} 535 {$rowHeight} re f";
            $ops[] = "0.90 0.92 0.94 RG 0.5 w 30 {$y} 535 {$rowHeight} re S";
            $ops[] = "BT /F1 9 Tf 0.45 0.50 0.55 rg 200 " . ($y + 6) . " Td (" . $this->escape("Aucun etudiant enregistre pour cette classe.") . ") Tj ET";
            $y -= $rowHeight;
        }

        // 5. Pied de page
        $ops[] = "0.80 0.84 0.88 RG 0.5 w 30 45 535 0.5 re S";
        $ops[] = "BT /F1 8 Tf 0.45 0.50 0.55 rg 30 32 Td (" . $this->escape("Document certifie genere automatiquement par School Attendance - Systeme de Gestion des Presences") . ") Tj ET";
        $ops[] = "BT /F1 8 Tf 0.45 0.50 0.55 rg 505 32 Td (" . $this->escape("Page 1 sur 1") . ") Tj ET";

        return implode("\n", $ops);
    }
}
