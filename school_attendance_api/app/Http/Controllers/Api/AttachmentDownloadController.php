<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Complaint;
use App\Models\ComplaintAttachment;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\Response;

class AttachmentDownloadController extends Controller
{
    /**
     * Téléchargement sécurisé d'une pièce jointe avec vérification fine selon le rôle :
     * - Étudiant : doit être l'auteur de la réclamation.
     * - Enseignant : doit être le responsable du cours associé à la séance de la réclamation.
     * - Directeur : autorisé pour supervision/décision.
     */
    public function download(Request $request, int $complaintId, int $attachmentId): Response
    {
        $user = $request->user();

        if (! $user) {
            return response()->json([
                'success' => false,
                'message' => 'Non authentifié.',
            ], 401);
        }

        $complaint = Complaint::with('attendanceRecord.session.assignment')->find($complaintId);

        if (! $complaint) {
            return response()->json([
                'success' => false,
                'message' => 'Réclamation introuvable.',
            ], 404);
        }

        // Vérification des droits selon le rôle
        if ($user->isStudent()) {
            $student = $user->student;
            if (! $student || $complaint->student_id !== $student->id) {
                return response()->json([
                    'success' => false,
                    'message' => 'Accès refusé : vous ne pouvez pas accéder aux pièces jointes de cette réclamation.',
                ], 403);
            }
        } elseif ($user->isTeacher()) {
            $teacher = $user->teacher;
            $teacherId = $complaint->attendanceRecord?->session?->assignment?->teacher_id;
            if (! $teacher || $teacherId !== $teacher->id) {
                return response()->json([
                    'success' => false,
                    'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de ce cours.',
                ], 403);
            }
        } elseif ($user->isDirector()) {
            // Le directeur a accès à toutes les pièces jointes
        } else {
            return response()->json([
                'success' => false,
                'message' => 'Rôle non autorisé.',
            ], 403);
        }

        $attachment = ComplaintAttachment::where('complaint_id', $complaint->id)
            ->where('id', $attachmentId)
            ->first();

        if (! $attachment) {
            return response()->json([
                'success' => false,
                'message' => 'Pièce jointe introuvable.',
            ], 404);
        }

        if (! Storage::disk('public')->exists($attachment->file_path)) {
            return response()->json([
                'success' => false,
                'message' => 'Le fichier demandé n\'existe pas sur le serveur.',
            ], 404);
        }

        $fullPath = Storage::disk('public')->path($attachment->file_path);

        return response()->download($fullPath, $attachment->original_filename, [
            'Content-Type' => $attachment->mime_type ?? 'application/octet-stream',
        ]);
    }
}
