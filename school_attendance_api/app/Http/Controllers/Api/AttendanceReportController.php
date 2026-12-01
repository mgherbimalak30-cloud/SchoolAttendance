<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\AttendanceReportService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class AttendanceReportController extends Controller
{
    protected AttendanceReportService $reportService;

    public function __construct(AttendanceReportService $reportService)
    {
        $this->reportService = $reportService;
    }

    /**
     * Aperçu JSON des données du rapport d'assiduité.
     */
    public function preview(Request $request): JsonResponse
    {
        $filters = $request->only(['class_id', 'month', 'start_date', 'end_date', 'session_id']);
        $reportData = $this->reportService->generateReportData($filters, $request->user());

        return response()->json([
            'success' => true,
            'message' => 'Données du rapport d\'assiduité générées avec succès.',
            'data' => $reportData,
        ], 200);
    }

    /**
     * Téléchargement du fichier de rapport (PDF ou Excel/CSV).
     */
    public function export(Request $request): Response
    {
        $filters = $request->only(['class_id', 'month', 'start_date', 'end_date', 'session_id']);
        $reportData = $this->reportService->generateReportData($filters, $request->user());

        $format = strtolower($request->query('format', 'pdf'));
        $className = preg_replace('/[^a-zA-Z0-9_\-]/', '_', $reportData['class']['name'] ?? 'classe');
        $dateSuffix = date('Ymd_His');

        if ($format === 'excel' || $format === 'xls') {
            $content = $this->reportService->exportExcel($reportData);
            $fileName = "rapport_assiduite_{$className}_{$dateSuffix}.xls";
            $contentType = 'application/vnd.ms-excel; charset=UTF-8';
        } elseif ($format === 'csv') {
            $content = $this->reportService->exportCsv($reportData);
            $fileName = "rapport_assiduite_{$className}_{$dateSuffix}.csv";
            $contentType = 'text/csv; charset=UTF-8';
        } else { // Par défaut : PDF
            $content = $this->reportService->exportPdf($reportData);
            $fileName = "rapport_assiduite_{$className}_{$dateSuffix}.pdf";
            $contentType = 'application/pdf';
        }

        return response($content, 200, [
            'Content-Type' => $contentType,
            'Content-Disposition' => "attachment; filename=\"{$fileName}\"",
            'Content-Length' => strlen($content),
            'Cache-Control' => 'no-cache, private',
        ]);
    }
}
