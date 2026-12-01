<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Student\DeclareAbsenceRequest;
use App\Http\Requests\Student\SubmitComplaintRequest;
use App\Http\Resources\AttendanceRecordResource;
use App\Http\Resources\ComplaintResource;
use App\Http\Resources\SessionResource;
use App\Models\AttendanceRecord;
use App\Models\AuditLog;
use App\Models\Complaint;
use App\Models\ComplaintAttachment;
use App\Models\Session;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

class StudentController extends Controller
{
    /**
     * Consulter l'emploi du temps de l'étudiant connecté selon sa classe.
     *
     * @param  Request  $request
     * @return JsonResponse
     */
    public function timetable(Request $request): JsonResponse
    {
        $student = $request->user()->student;

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Profil étudiant introuvable pour ce compte.',
            ], 404);
        }

        // Récupérer les identifiants des classes actives de l'étudiant
        $classIds = $student->enrollments()
            ->where('status', 'ACTIF')
            ->pluck('class_id');

        if ($classIds->isEmpty()) {
            return response()->json([
                'success' => true,
                'message' => 'Aucune classe active associée à cet étudiant.',
                'data' => [],
            ], 200);
        }

        // Filtrer les séances de cours de ces classes
        $query = Session::query()
            ->whereHas('assignment', function ($q) use ($classIds) {
                $q->whereIn('class_id', $classIds);
            })
            ->with([
                'assignment.subject',
                'assignment.teacher.user',
                'assignment.schoolClass',
            ]);

        // Filtre optionnel : date de début
        if ($request->filled('start_date')) {
            $query->whereDate('session_date', '>=', $request->start_date);
        }

        // Filtre optionnel : date de fin
        if ($request->filled('end_date')) {
            $query->whereDate('session_date', '<=', $request->end_date);
        }

        // Filtre optionnel : statut de la séance (PLANIFIEE, EFFECTUEE, ANNULEE)
        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        $sessions = $query->orderBy('session_date', 'asc')
            ->orderBy('start_time', 'asc')
            ->get();

        return response()->json([
            'success' => true,
            'message' => 'Emploi du temps récupéré avec succès.',
            'count' => $sessions->count(),
            'data' => SessionResource::collection($sessions),
        ], 200);
    }

    /**
     * Consulter le bilan personnel et l'historique des présences/absences/retards de l'étudiant.
     *
     * @param  Request  $request
     * @return JsonResponse
     */
    public function attendances(Request $request): JsonResponse
    {
        $student = $request->user()->student;

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Profil étudiant introuvable pour ce compte.',
            ], 404);
        }

        // Construction de la requête filtrée
        $query = AttendanceRecord::query()
            ->where('student_id', $student->id)
            ->with([
                'session.assignment.subject',
                'session.assignment.teacher.user',
                'complaint',
            ]);

        // Filtre par statut (PRESENT, ABSENT, RETARD)
        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        // Filtre par statut de justification (AUCUN, EN_ATTENTE, JUSTIFIEE, NON_JUSTIFIEE)
        if ($request->filled('justification_status')) {
            $query->where('justification_status', $request->justification_status);
        }

        // Filtre par matière (ID matière)
        if ($request->filled('subject_id')) {
            $query->whereHas('session.assignment', function ($q) use ($request) {
                $q->where('subject_id', $request->subject_id);
            });
        }

        // Filtre par date exacte
        if ($request->filled('date')) {
            $query->whereHas('session', function ($q) use ($request) {
                $q->whereDate('session_date', $request->date);
            });
        }

        // Filtre par intervalle de dates
        if ($request->filled('start_date')) {
            $query->whereHas('session', function ($q) use ($request) {
                $q->whereDate('session_date', '>=', $request->start_date);
            });
        }

        if ($request->filled('end_date')) {
            $query->whereHas('session', function ($q) use ($request) {
                $q->whereDate('session_date', '<=', $request->end_date);
            });
        }

        $records = $query->orderByDesc('id')->get();

        // Statistiques globales de l'étudiant (bilan d'assiduité)
        $allRecords = AttendanceRecord::where('student_id', $student->id)->get();
        $totalCount = $allRecords->count();
        $presentsCount = $allRecords->where('status', 'PRESENT')->count();
        $absencesCount = $allRecords->where('status', 'ABSENT')->count();
        $latesCount = $allRecords->where('status', 'RETARD')->count();
        $justifiedCount = $allRecords->where('status', 'ABSENT')->where('justification_status', 'JUSTIFIEE')->count();
        $pendingCount = $allRecords->where('justification_status', 'EN_ATTENTE')->count();

        $attendanceRate = $totalCount > 0 ? round(($presentsCount / $totalCount) * 100, 2) : 100.0;

        return response()->json([
            'success' => true,
            'message' => 'Historique des présences récupéré avec succès.',
            'summary' => [
                'total_records' => $totalCount,
                'presents' => $presentsCount,
                'absences' => $absencesCount,
                'lates' => $latesCount,
                'justified_absences' => $justifiedCount,
                'pending_justifications' => $pendingCount,
                'attendance_rate' => $attendanceRate,
            ],
            'count' => $records->count(),
            'data' => AttendanceRecordResource::collection($records),
        ], 200);
    }

    /**
     * Déclarer une absence pour une séance de cours.
     *
     * @param  DeclareAbsenceRequest  $request
     * @return JsonResponse
     */
    public function declareAbsence(DeclareAbsenceRequest $request): JsonResponse
    {
        $student = $request->user()->student;

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Profil étudiant introuvable pour ce compte.',
            ], 404);
        }

        $session = Session::with('assignment.schoolClass')->find($request->session_id);

        if (! $session) {
            return response()->json([
                'success' => false,
                'message' => 'Séance introuvable.',
            ], 404);
        }

        if ($session->status === 'ANNULEE') {
            return response()->json([
                'success' => false,
                'message' => 'Impossible de déclarer une absence pour une séance annulée.',
            ], 422);
        }

        // Vérifier que l'étudiant est bien inscrit dans la classe de cette séance
        $classId = $session->assignment?->class_id;
        $isEnrolled = $student->enrollments()
            ->where('class_id', $classId)
            ->where('status', 'ACTIF')
            ->exists();

        if (! $isEnrolled) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas inscrit dans la classe associée à cette séance.',
            ], 403);
        }

        // Vérifier si un enregistrement existe déjà
        $existingRecord = AttendanceRecord::where('session_id', $session->id)
            ->where('student_id', $student->id)
            ->first();

        if ($existingRecord) {
            if ($existingRecord->declared_by_student) {
                return response()->json([
                    'success' => false,
                    'message' => 'Vous avez déjà déclaré une absence pour cette séance.',
                ], 422);
            }

            if ($existingRecord->teacher_confirmed) {
                return response()->json([
                    'success' => false,
                    'message' => 'L\'émargement de cette séance a déjà été validé par l\'enseignant. Veuillez soumettre une réclamation si nécessaire.',
                ], 422);
            }

            // Mettre à jour l'enregistrement existant
            $existingRecord->update([
                'status' => 'ABSENT',
                'declared_by_student' => true,
                'justification_status' => 'EN_ATTENTE',
                'student_reason' => $request->reason,
            ]);
            $record = $existingRecord;
        } else {
            // Créer une nouvelle déclaration d'absence
            $record = AttendanceRecord::create([
                'session_id' => $session->id,
                'student_id' => $student->id,
                'status' => 'ABSENT',
                'declared_by_student' => true,
                'justification_status' => 'EN_ATTENTE',
                'teacher_confirmed' => false,
                'student_reason' => $request->reason,
            ]);
        }

        // Journal d'audit
        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'STUDENT_DECLARE_ABSENCE',
            'entity_type' => 'AttendanceRecord',
            'entity_id' => $record->id,
            'old_values' => null,
            'new_values' => [
                'session_id' => $session->id,
                'status' => 'ABSENT',
                'student_reason' => $request->reason,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Déclaration d\'absence enregistrée avec succès.',
            'data' => new AttendanceRecordResource($record->load([
                'session.assignment.subject',
                'session.assignment.teacher.user',
                'complaint',
            ])),
        ], 201);
    }

    /**
     * Déposer une réclamation ou un justificatif d'absence/retard.
     *
     * @param  SubmitComplaintRequest  $request
     * @return JsonResponse
     */
    public function submitComplaint(SubmitComplaintRequest $request): JsonResponse
    {
        $student = $request->user()->student;

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Profil étudiant introuvable pour ce compte.',
            ], 404);
        }

        $record = AttendanceRecord::with('session')->find($request->attendance_record_id);

        if (! $record) {
            return response()->json([
                'success' => false,
                'message' => 'Émargement introuvable.',
            ], 404);
        }

        // Sécurité : l'émargement doit appartenir à l'étudiant connecté
        if ($record->student_id !== $student->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas autorisé à soumettre une réclamation pour cet émargement.',
            ], 403);
        }

        // Règle métier : impossible de contester un émargement PRESENT
        if ($record->status === 'PRESENT') {
            return response()->json([
                'success' => false,
                'message' => 'Impossible de déposer une réclamation pour une séance où vous êtes marqué présent.',
            ], 422);
        }

        // Règle d'unicité : une seule réclamation par émargement
        if (Complaint::where('attendance_record_id', $record->id)->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'Une réclamation ou un justificatif a déjà été déposé pour cet émargement.',
            ], 422);
        }

        // Créer la réclamation
        $complaint = Complaint::create([
            'attendance_record_id' => $record->id,
            'student_id' => $student->id,
            'subject' => $request->subject,
            'description' => $request->description,
            'status' => 'EN_ATTENTE',
        ]);

        // Gérer la pièce jointe éventuelle
        if ($request->hasFile('attachment')) {
            $file = $request->file('attachment');
            $originalName = $file->getClientOriginalName();
            $mimeType = $file->getClientMimeType() ?: $file->getMimeType();
            $fileSize = $file->getSize();
            $path = $file->store('justifications', 'public');

            ComplaintAttachment::create([
                'complaint_id' => $complaint->id,
                'file_path' => $path,
                'original_filename' => $originalName,
                'mime_type' => $mimeType,
                'file_size' => $fileSize,
            ]);
        }

        // Mettre à jour le statut du justificatif sur l'enregistrement de présence
        $record->update([
            'justification_status' => 'EN_ATTENTE',
        ]);

        // Journaliser dans l'audit log
        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'STUDENT_SUBMIT_COMPLAINT',
            'entity_type' => 'Complaint',
            'entity_id' => $complaint->id,
            'old_values' => null,
            'new_values' => [
                'attendance_record_id' => $record->id,
                'subject' => $request->subject,
                'status' => 'EN_ATTENTE',
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Réclamation et justificatif transmis avec succès.',
            'data' => new ComplaintResource($complaint->load([
                'attendanceRecord.session.assignment.subject',
                'attachments',
            ])),
        ], 201);
    }

    /**
     * Consulter la liste de ses réclamations / justificatifs.
     *
     * @param  Request  $request
     * @return JsonResponse
     */
    public function complaints(Request $request): JsonResponse
    {
        $student = $request->user()->student;

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Profil étudiant introuvable pour ce compte.',
            ], 404);
        }

        $query = Complaint::query()
            ->where('student_id', $student->id)
            ->with([
                'attendanceRecord.session.assignment.subject',
                'attachments',
            ]);

        // Filtre optionnel par statut (EN_ATTENTE, ACCEPTEE, REFUSEE)
        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        $complaints = $query->orderByDesc('id')->get();

        return response()->json([
            'success' => true,
            'message' => 'Liste des réclamations récupérée avec succès.',
            'count' => $complaints->count(),
            'data' => ComplaintResource::collection($complaints),
        ], 200);
    }

    /**
     * Consulter le détail d'une réclamation spécifique.
     *
     * @param  Request  $request
     * @param  int  $id
     * @return JsonResponse
     */
    public function showComplaint(Request $request, int $id): JsonResponse
    {
        $student = $request->user()->student;

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Profil étudiant introuvable pour ce compte.',
            ], 404);
        }

        $complaint = Complaint::with([
            'attendanceRecord.session.assignment.subject',
            'attachments',
        ])->find($id);

        if (! $complaint) {
            return response()->json([
                'success' => false,
                'message' => 'Réclamation introuvable.',
            ], 404);
        }

        // Sécurité : vérifier que la réclamation appartient bien à l'étudiant
        if ($complaint->student_id !== $student->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'avez pas accès à cette réclamation.',
            ], 403);
        }

        return response()->json([
            'success' => true,
            'message' => 'Détails de la réclamation récupérés avec succès.',
            'data' => new ComplaintResource($complaint),
        ], 200);
    }

    /**
     * Télécharger de façon sécurisée une pièce jointe de réclamation.
     *
     * @param  Request  $request
     * @param  int  $complaintId
     * @param  int  $attachmentId
     * @return \Symfony\Component\HttpFoundation\Response
     */
    public function downloadAttachment(Request $request, int $complaintId, int $attachmentId): \Symfony\Component\HttpFoundation\Response
    {
        $student = $request->user()->student;

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Profil étudiant introuvable pour ce compte.',
            ], 404);
        }

        $complaint = Complaint::find($complaintId);

        if (! $complaint) {
            return response()->json([
                'success' => false,
                'message' => 'Réclamation introuvable.',
            ], 404);
        }

        if ($complaint->student_id !== $student->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous ne pouvez pas accéder aux pièces jointes de cette réclamation.',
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

        return Storage::disk('public')->download($attachment->file_path, $attachment->original_filename);
    }

    /**
     * Tableau de bord synthétique complet de l'espace étudiant (Mobile/Web).
     *
     * @param  Request  $request
     * @return JsonResponse
     */
    public function dashboard(Request $request): JsonResponse
    {
        $student = $request->user()->student;

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Profil étudiant introuvable pour ce compte.',
            ], 404);
        }

        // Classes actives
        $activeEnrollments = $student->enrollments()
            ->where('status', 'ACTIF')
            ->with('schoolClass')
            ->get();
        $classIds = $activeEnrollments->pluck('class_id');

        // Bilan des présences
        $allRecords = AttendanceRecord::where('student_id', $student->id)->get();
        $totalCount = $allRecords->count();
        $presentsCount = $allRecords->where('status', 'PRESENT')->count();
        $absencesCount = $allRecords->where('status', 'ABSENT')->count();
        $latesCount = $allRecords->where('status', 'RETARD')->count();
        $justifiedCount = $allRecords->where('status', 'ABSENT')->where('justification_status', 'JUSTIFIEE')->count();
        $pendingJustifications = $allRecords->where('justification_status', 'EN_ATTENTE')->count();
        $unjustifiedAbsences = $allRecords->where('status', 'ABSENT')->where('justification_status', 'AUCUN')->count();

        $attendanceRate = $totalCount > 0 ? round(($presentsCount / $totalCount) * 100, 2) : 100.0;

        // Prochaines séances (à partir d'aujourd'hui)
        $upcomingSessions = Session::whereHas('assignment', function ($q) use ($classIds) {
                $q->whereIn('class_id', $classIds);
            })
            ->whereDate('session_date', '>=', now()->toDateString())
            ->where('status', '!=', 'ANNULEE')
            ->with(['assignment.subject', 'assignment.teacher.user'])
            ->orderBy('session_date', 'asc')
            ->orderBy('start_time', 'asc')
            ->take(5)
            ->get();

        // Réclamations récentes
        $complaints = Complaint::where('student_id', $student->id)->get();
        $pendingComplaintsCount = $complaints->where('status', 'EN_ATTENTE')->count();

        return response()->json([
            'success' => true,
            'message' => 'Tableau de bord étudiant récupéré avec succès.',
            'data' => [
                'student' => [
                    'id' => $student->id,
                    'student_number' => $student->student_number,
                    'name' => $request->user()->name,
                    'email' => $request->user()->email,
                    'classes' => $activeEnrollments->map(function ($enrollment) {
                        return [
                            'id' => $enrollment->schoolClass->id,
                            'name' => $enrollment->schoolClass->name,
                            'level' => $enrollment->schoolClass->level,
                            'academic_year' => $enrollment->academic_year,
                        ];
                    }),
                ],
                'summary' => [
                    'total_records' => $totalCount,
                    'attendance_rate' => $attendanceRate,
                    'presents' => $presentsCount,
                    'absences' => $absencesCount,
                    'lates' => $latesCount,
                    'justified_absences' => $justifiedCount,
                    'pending_justifications' => $pendingJustifications,
                    'unjustified_absences' => $unjustifiedAbsences,
                    'pending_complaints' => $pendingComplaintsCount,
                ],
                'upcoming_sessions' => SessionResource::collection($upcomingSessions),
            ],
        ], 200);
    }
}
