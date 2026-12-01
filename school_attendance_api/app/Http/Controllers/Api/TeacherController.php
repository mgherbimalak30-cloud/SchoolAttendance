<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Teacher\RecordAttendancesRequest;
use App\Http\Requests\Teacher\ReviewAbsenceDeclarationRequest;
use App\Http\Requests\Teacher\ReviewComplaintRequest;
use App\Http\Requests\Teacher\UpdateAttendanceRequest;
use App\Http\Resources\AttendanceRecordResource;
use App\Http\Resources\ComplaintResource;
use App\Http\Resources\SessionResource;
use App\Http\Resources\TeachingAssignmentResource;
use App\Models\AttendanceRecord;
use App\Models\AuditLog;
use App\Models\Complaint;
use App\Models\ComplaintAttachment;
use App\Models\Enrollment;
use App\Models\SchoolClass;
use App\Models\Session;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\Response;

class TeacherController extends Controller
{
    /**
     * Récupérer le profil enseignant de l'utilisateur authentifié.
     */
    private function getTeacher(Request $request)
    {
        return $request->user()->teacher;
    }

    /**
     * 1. Tableau de bord Enseignant.
     */
    public function dashboard(Request $request): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $assignmentIds = $teacher->assignments()->pluck('id');
        $sessionIds = Session::whereIn('teaching_assignment_id', $assignmentIds)->pluck('id');
        $classIds = $teacher->assignments()->pluck('class_id')->unique();

        // 1. Étudiants distincts formés
        $totalStudents = Enrollment::whereIn('class_id', $classIds)
            ->where('status', 'ACTIF')
            ->distinct('student_id')
            ->count('student_id');

        // 2. Séances aujourd'hui
        $todayDate = now()->toDateString();
        $todaySessions = Session::whereIn('teaching_assignment_id', $assignmentIds)
            ->whereDate('session_date', $todayDate)
            ->with(['assignment.subject', 'assignment.schoolClass'])
            ->orderBy('start_time')
            ->get();

        // 3. Statistiques de présence
        $records = AttendanceRecord::whereIn('session_id', $sessionIds)->get();
        $totalRecords = $records->count();
        $absencesCount = $records->where('status', 'ABSENT')->count();
        $presentsCount = $records->where('status', 'PRESENT')->count();
        $latesCount = $records->where('status', 'RETARD')->count();

        // 4. Déclarations d'absence en attente de confirmation enseignant
        $pendingDeclarationsCount = AttendanceRecord::whereIn('session_id', $sessionIds)
            ->where('declared_by_student', true)
            ->where('teacher_confirmed', false)
            ->count();

        // 5. Réclamations d'étudiants en attente de traitement
        $pendingComplaintsCount = Complaint::whereHas('attendanceRecord', function ($q) use ($sessionIds) {
            $q->whereIn('session_id', $sessionIds);
        })->where('status', 'EN_ATTENTE')->count();

        return response()->json([
            'success' => true,
            'message' => 'Tableau de bord enseignant récupéré avec succès.',
            'data' => [
                'teacher' => [
                    'id' => $teacher->id,
                    'teacher_number' => $teacher->teacher_number,
                    'name' => $request->user()->name,
                    'email' => $request->user()->email,
                    'specialty' => $teacher->specialty,
                ],
                'summary' => [
                    'today_sessions_count' => $todaySessions->count(),
                    'total_students' => $totalStudents,
                    'total_absences' => $absencesCount,
                    'total_presents' => $presentsCount,
                    'total_lates' => $latesCount,
                    'pending_absence_declarations' => $pendingDeclarationsCount,
                    'pending_complaints' => $pendingComplaintsCount,
                ],
                'today_sessions' => SessionResource::collection($todaySessions),
            ],
        ], 200);
    }

    /**
     * 2. Consulter les cours/matières affectés à l'enseignant.
     */
    public function courses(Request $request): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $assignments = $teacher->assignments()
            ->with(['subject', 'schoolClass'])
            ->get();

        return response()->json([
            'success' => true,
            'message' => 'Affectations d\'enseignement récupérées avec succès.',
            'count' => $assignments->count(),
            'data' => TeachingAssignmentResource::collection($assignments),
        ], 200);
    }

    /**
     * 3. Consulter les séances de cours de l'enseignant.
     */
    public function sessions(Request $request): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $assignmentIds = $teacher->assignments()->pluck('id');

        $query = Session::whereIn('teaching_assignment_id', $assignmentIds)
            ->with(['assignment.subject', 'assignment.schoolClass', 'assignment.teacher.user']);

        // Filtre par date exacte
        if ($request->filled('date')) {
            $query->whereDate('session_date', $request->date);
        }

        // Filtre par plage de dates
        if ($request->filled('start_date')) {
            $query->whereDate('session_date', '>=', $request->start_date);
        }
        if ($request->filled('end_date')) {
            $query->whereDate('session_date', '<=', $request->end_date);
        }

        // Filtre par statut
        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        // Filtre par classe
        if ($request->filled('class_id')) {
            $query->whereHas('assignment', function ($q) use ($request) {
                $q->where('class_id', $request->class_id);
            });
        }

        // Filtre par matière
        if ($request->filled('subject_id')) {
            $query->whereHas('assignment', function ($q) use ($request) {
                $q->where('subject_id', $request->subject_id);
            });
        }

        $sessions = $query->orderBy('session_date', 'desc')
            ->orderBy('start_time', 'asc')
            ->get();

        return response()->json([
            'success' => true,
            'message' => 'Séances récupérées avec succès.',
            'count' => $sessions->count(),
            'data' => SessionResource::collection($sessions),
        ], 200);
    }

    /**
     * 4. Consulter le détail d'une séance spécifique.
     */
    public function showSession(Request $request, int $id): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $session = Session::with(['assignment.subject', 'assignment.schoolClass', 'assignment.teacher.user'])->find($id);

        if (! $session) {
            return response()->json([
                'success' => false,
                'message' => 'Séance introuvable.',
            ], 404);
        }

        // Vérification stricte des permissions de l'enseignant
        if ($session->assignment->teacher_id !== $teacher->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de cette séance.',
            ], 403);
        }

        $records = $session->attendanceRecords;
        $totalStudents = Enrollment::where('class_id', $session->assignment->class_id)
            ->where('status', 'ACTIF')
            ->count();

        return response()->json([
            'success' => true,
            'message' => 'Détails de la séance récupérés avec succès.',
            'data' => [
                'session' => new SessionResource($session),
                'metrics' => [
                    'class_students_count' => $totalStudents,
                    'recorded_attendances_count' => $records->count(),
                    'presents_count' => $records->where('status', 'PRESENT')->count(),
                    'absences_count' => $records->where('status', 'ABSENT')->count(),
                    'lates_count' => $records->where('status', 'RETARD')->count(),
                    'is_completed' => $session->status === 'EFFECTUEE',
                ],
            ],
        ], 200);
    }

    /**
     * 5. Emploi du temps de l'enseignant.
     */
    public function timetable(Request $request): JsonResponse
    {
        // Réutilise la méthode sessions avec le tri chronologique ascendant
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $assignmentIds = $teacher->assignments()->pluck('id');

        $query = Session::whereIn('teaching_assignment_id', $assignmentIds)
            ->with(['assignment.subject', 'assignment.schoolClass', 'assignment.teacher.user']);

        if ($request->filled('start_date')) {
            $query->whereDate('session_date', '>=', $request->start_date);
        }
        if ($request->filled('end_date')) {
            $query->whereDate('session_date', '<=', $request->end_date);
        }
        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        $sessions = $query->orderBy('session_date', 'asc')
            ->orderBy('start_time', 'asc')
            ->get();

        return response()->json([
            'success' => true,
            'message' => 'Emploi du temps enseignant récupéré avec succès.',
            'count' => $sessions->count(),
            'data' => SessionResource::collection($sessions),
        ], 200);
    }

    /**
     * 6. Consulter la liste des étudiants d'une classe enseignée.
     */
    public function classStudents(Request $request, int $classId): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        // Vérification : l'enseignant intervient-il dans cette classe ?
        $isTeacherClass = $teacher->assignments()->where('class_id', $classId)->exists();

        if (! $isTeacherClass) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'enseignez dans aucune matière pour cette classe.',
            ], 403);
        }

        $schoolClass = SchoolClass::find($classId);

        if (! $schoolClass) {
            return response()->json([
                'success' => false,
                'message' => 'Classe introuvable.',
            ], 404);
        }

        $enrollments = Enrollment::where('class_id', $classId)
            ->where('status', 'ACTIF')
            ->with(['student.user'])
            ->get();

        $students = $enrollments->map(function ($enrollment) {
            $student = $enrollment->student;
            return [
                'id' => $student->id,
                'student_number' => $student->student_number,
                'name' => $student->user?->name,
                'email' => $student->user?->email,
                'phone' => $student->user?->phone,
                'birth_date' => $student->birth_date ? $student->birth_date->format('Y-m-d') : null,
                'enrollment_date' => $enrollment->created_at?->toISOString(),
            ];
        });

        return response()->json([
            'success' => true,
            'message' => 'Liste des étudiants de la classe récupérée avec succès.',
            'class' => [
                'id' => $schoolClass->id,
                'name' => $schoolClass->name,
                'level' => $schoolClass->level,
                'academic_year' => $schoolClass->academic_year,
            ],
            'count' => $students->count(),
            'data' => $students,
        ], 200);
    }

    /**
     * 7. Feuille d'émargement / Roster complet d'une séance.
     */
    public function sessionRoster(Request $request, int $sessionId): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $session = Session::with(['assignment.subject', 'assignment.schoolClass'])->find($sessionId);

        if (! $session) {
            return response()->json([
                'success' => false,
                'message' => 'Séance introuvable.',
            ], 404);
        }

        // Vérification des droits enseignant
        if ($session->assignment->teacher_id !== $teacher->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de cette séance.',
            ], 403);
        }

        $classId = $session->assignment->class_id;

        // Étudiants actifs inscrits dans la classe
        $enrollments = Enrollment::where('class_id', $classId)
            ->where('status', 'ACTIF')
            ->with('student.user')
            ->get();

        // Émargements existants pour cette séance
        $records = AttendanceRecord::where('session_id', $session->id)
            ->with('complaint')
            ->get()
            ->keyBy('student_id');

        $roster = $enrollments->map(function ($enrollment) use ($records) {
            $student = $enrollment->student;
            $record = $records->get($student->id);

            return [
                'student' => [
                    'id' => $student->id,
                    'student_number' => $student->student_number,
                    'name' => $student->user?->name,
                    'email' => $student->user?->email,
                ],
                'attendance' => $record ? [
                    'id' => $record->id,
                    'status' => $record->status,
                    'declared_by_student' => (bool) $record->declared_by_student,
                    'student_reason' => $record->student_reason,
                    'justification_status' => $record->justification_status,
                    'teacher_confirmed' => (bool) $record->teacher_confirmed,
                    'has_complaint' => (bool) $record->complaint,
                    'complaint_status' => $record->complaint?->status,
                ] : null,
            ];
        });

        return response()->json([
            'success' => true,
            'message' => 'Feuille d\'émargement de la séance récupérée avec succès.',
            'session' => [
                'id' => $session->id,
                'date' => $session->session_date ? $session->session_date->format('Y-m-d') : null,
                'start_time' => substr($session->start_time ?? '', 0, 5),
                'end_time' => substr($session->end_time ?? '', 0, 5),
                'room' => $session->room,
                'status' => $session->status,
                'subject' => [
                    'id' => $session->assignment->subject?->id,
                    'name' => $session->assignment->subject?->name,
                    'code' => $session->assignment->subject?->code,
                ],
                'class' => [
                    'id' => $session->assignment->schoolClass?->id,
                    'name' => $session->assignment->schoolClass?->name,
                ],
            ],
            'summary' => [
                'total_students' => $enrollments->count(),
                'recorded_count' => $records->count(),
                'presents_count' => $records->where('status', 'PRESENT')->count(),
                'absences_count' => $records->where('status', 'ABSENT')->count(),
                'lates_count' => $records->where('status', 'RETARD')->count(),
            ],
            'roster' => $roster,
        ], 200);
    }

    /**
     * 8. Enregistrer les présences/absences/retards pour une séance (Émargement de masse ou partiel).
     */
    public function recordAttendances(RecordAttendancesRequest $request, int $sessionId): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $session = Session::with('assignment')->find($sessionId);

        if (! $session) {
            return response()->json([
                'success' => false,
                'message' => 'Séance introuvable.',
            ], 404);
        }

        // Vérification des droits
        if ($session->assignment->teacher_id !== $teacher->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de cette séance.',
            ], 403);
        }

        if ($session->status === 'ANNULEE') {
            return response()->json([
                'success' => false,
                'message' => 'Impossible d\'enregistrer l\'émargement pour une séance annulée.',
            ], 422);
        }

        $classId = $session->assignment->class_id;
        $enrolledStudentIds = Enrollment::where('class_id', $classId)
            ->where('status', 'ACTIF')
            ->pluck('student_id')
            ->toArray();

        $savedRecords = [];

        foreach ($request->attendances as $item) {
            $studentId = $item['student_id'];
            $status = $item['status'];
            $reason = $item['student_reason'] ?? null;

            // Sécurité : l'étudiant doit appartenir à la classe de la séance
            if (! in_array($studentId, $enrolledStudentIds)) {
                return response()->json([
                    'success' => false,
                    'message' => "L'étudiant ID {$studentId} n'est pas inscrit dans la classe de cette séance.",
                ], 422);
            }

            // Récupérer enregistrement existant (ex: déclaration préalable de l'étudiant)
            $existing = AttendanceRecord::where('session_id', $session->id)
                ->where('student_id', $studentId)
                ->first();

            $record = AttendanceRecord::updateOrCreate(
                [
                    'session_id' => $session->id,
                    'student_id' => $studentId,
                ],
                [
                    'status' => $status,
                    'teacher_confirmed' => true,
                    // Si l'étudiant avait déjà déclaré un motif, on le conserve sauf si fourni
                    'student_reason' => $reason ?? $existing?->student_reason,
                    // Si marqué PRESENT par l'enseignant, pas besoin de justificatif
                    'justification_status' => $status === 'PRESENT' ? 'AUCUN' : ($existing?->justification_status ?? 'AUCUN'),
                ]
            );

            $savedRecords[] = $record;
        }

        // Si la séance était PLANIFIEE, basculer son statut en EFFECTUEE
        if ($session->status === 'PLANIFIEE') {
            $session->update(['status' => 'EFFECTUEE']);
        }

        // Journaliser l'émargement dans l'audit log
        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'TEACHER_RECORD_ATTENDANCES',
            'entity_type' => 'Session',
            'entity_id' => $session->id,
            'old_values' => null,
            'new_values' => [
                'session_id' => $session->id,
                'count' => count($savedRecords),
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        $recordsCollection = AttendanceRecord::whereIn('id', collect($savedRecords)->pluck('id'))
            ->with([
                'session.assignment.subject',
                'session.assignment.teacher.user',
                'complaint',
            ])
            ->get();

        return response()->json([
            'success' => true,
            'message' => 'Émargement enregistré et validé avec succès par l\'enseignant.',
            'count' => $recordsCollection->count(),
            'data' => AttendanceRecordResource::collection($recordsCollection),
        ], 200);
    }

    /**
     * 9. Mettre à jour un émargement individuel existant.
     */
    public function updateAttendance(UpdateAttendanceRequest $request, int $recordId): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $record = AttendanceRecord::with('session.assignment')->find($recordId);

        if (! $record) {
            return response()->json([
                'success' => false,
                'message' => 'Émargement introuvable.',
            ], 404);
        }

        // Sécurité
        if ($record->session->assignment->teacher_id !== $teacher->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de cette séance.',
            ], 403);
        }

        $oldValues = [
            'status' => $record->status,
            'teacher_confirmed' => $record->teacher_confirmed,
            'student_reason' => $record->student_reason,
        ];

        $newValues = [
            'status' => $request->status,
            'teacher_confirmed' => $request->input('teacher_confirmed', true),
        ];

        if ($request->has('student_reason')) {
            $newValues['student_reason'] = $request->student_reason;
        }

        if ($request->status === 'PRESENT') {
            $newValues['justification_status'] = 'AUCUN';
        }

        $record->update($newValues);

        // Journal d'audit
        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'TEACHER_UPDATE_ATTENDANCE',
            'entity_type' => 'AttendanceRecord',
            'entity_id' => $record->id,
            'old_values' => $oldValues,
            'new_values' => $newValues,
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Émargement mis à jour avec succès.',
            'data' => new AttendanceRecordResource($record->load([
                'session.assignment.subject',
                'session.assignment.teacher.user',
                'complaint',
            ])),
        ], 200);
    }

    /**
     * 10. Consulter les déclarations d'absence soumises par les étudiants pour ses séances.
     */
    public function absenceDeclarations(Request $request): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $assignmentIds = $teacher->assignments()->pluck('id');
        $sessionIds = Session::whereIn('teaching_assignment_id', $assignmentIds)->pluck('id');

        $query = AttendanceRecord::whereIn('session_id', $sessionIds)
            ->where('declared_by_student', true)
            ->with([
                'student.user',
                'session.assignment.subject',
                'session.assignment.schoolClass',
                'complaint',
            ]);

        // Filtre par statut de confirmation enseignant
        if ($request->has('teacher_confirmed')) {
            $query->where('teacher_confirmed', $request->boolean('teacher_confirmed'));
        }

        // Filtre par séance
        if ($request->filled('session_id')) {
            $query->where('session_id', $request->session_id);
        }

        $declarations = $query->orderByDesc('id')->get();

        return response()->json([
            'success' => true,
            'message' => 'Déclarations d\'absence récupérées avec succès.',
            'count' => $declarations->count(),
            'data' => AttendanceRecordResource::collection($declarations),
        ], 200);
    }

    /**
     * 11. Confirmer ou corriger une déclaration d'absence étudiant.
     */
    public function reviewAbsenceDeclaration(ReviewAbsenceDeclarationRequest $request, int $id): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $record = AttendanceRecord::with('session.assignment')->find($id);

        if (! $record) {
            return response()->json([
                'success' => false,
                'message' => 'Déclaration d\'absence introuvable.',
            ], 404);
        }

        // Sécurité
        if ($record->session->assignment->teacher_id !== $teacher->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de cette séance.',
            ], 403);
        }

        if (! $record->declared_by_student) {
            return response()->json([
                'success' => false,
                'message' => 'Cet émargement n\'est pas une déclaration d\'absence soumise par un étudiant.',
            ], 422);
        }

        $oldStatus = $record->status;
        $newStatus = $request->input('status', $record->status);

        $record->update([
            'status' => $newStatus,
            'teacher_confirmed' => $request->boolean('teacher_confirmed', true),
        ]);

        // Audit Log
        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'TEACHER_CONFIRM_ABSENCE_DECLARATION',
            'entity_type' => 'AttendanceRecord',
            'entity_id' => $record->id,
            'old_values' => ['status' => $oldStatus, 'teacher_confirmed' => false],
            'new_values' => [
                'status' => $newStatus,
                'teacher_confirmed' => true,
                'teacher_comment' => $request->input('teacher_comment'),
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Déclaration d\'absence traitée et confirmée avec succès.',
            'data' => new AttendanceRecordResource($record->load([
                'session.assignment.subject',
                'session.assignment.teacher.user',
                'complaint',
            ])),
        ], 200);
    }

    /**
     * 12. Consulter les réclamations concernant ses cours.
     */
    public function complaints(Request $request): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $assignmentIds = $teacher->assignments()->pluck('id');
        $sessionIds = Session::whereIn('teaching_assignment_id', $assignmentIds)->pluck('id');

        $query = Complaint::whereHas('attendanceRecord', function ($q) use ($sessionIds) {
            $q->whereIn('session_id', $sessionIds);
        })->with([
            'attendanceRecord.session.assignment.subject',
            'attendanceRecord.student.user',
            'attachments',
        ]);

        // Filtre par statut
        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        $complaints = $query->orderByDesc('id')->get();

        return response()->json([
            'success' => true,
            'message' => 'Réclamations relatives aux cours de l\'enseignant récupérées avec succès.',
            'count' => $complaints->count(),
            'data' => ComplaintResource::collection($complaints),
        ], 200);
    }

    /**
     * 13. Consulter le détail d'une réclamation.
     */
    public function showComplaint(Request $request, int $id): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $complaint = Complaint::with([
            'attendanceRecord.session.assignment.subject',
            'attendanceRecord.student.user',
            'attachments',
        ])->find($id);

        if (! $complaint) {
            return response()->json([
                'success' => false,
                'message' => 'Réclamation introuvable.',
            ], 404);
        }

        // Sécurité
        if ($complaint->attendanceRecord->session->assignment->teacher_id !== $teacher->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant de la séance contestée.',
            ], 403);
        }

        return response()->json([
            'success' => true,
            'message' => 'Détails de la réclamation récupérés avec succès.',
            'data' => new ComplaintResource($complaint),
        ], 200);
    }

    /**
     * 14. Examiner / commenter / traiter une réclamation étudiant.
     */
    public function reviewComplaint(ReviewComplaintRequest $request, int $id): JsonResponse
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $complaint = Complaint::with('attendanceRecord.session.assignment')->find($id);

        if (! $complaint) {
            return response()->json([
                'success' => false,
                'message' => 'Réclamation introuvable.',
            ], 404);
        }

        // Sécurité
        if ($complaint->attendanceRecord->session->assignment->teacher_id !== $teacher->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant de la séance contestée.',
            ], 403);
        }

        $oldValues = [
            'status' => $complaint->status,
            'teacher_comment' => $complaint->teacher_comment,
        ];

        $complaint->teacher_comment = $request->teacher_comment;

        if ($request->filled('status')) {
            $newStatus = $request->status;
            $complaint->status = $newStatus;

            if ($newStatus === 'ACCEPTEE') {
                $complaint->resolved_at = now();
                $complaint->attendanceRecord->update(['justification_status' => 'JUSTIFIEE']);
            } elseif ($newStatus === 'REFUSEE') {
                $complaint->resolved_at = now();
                $complaint->attendanceRecord->update(['justification_status' => 'NON_JUSTIFIEE']);
            }
        }

        $complaint->save();

        // Audit Log
        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'TEACHER_REVIEW_COMPLAINT',
            'entity_type' => 'Complaint',
            'entity_id' => $complaint->id,
            'old_values' => $oldValues,
            'new_values' => [
                'status' => $complaint->status,
                'teacher_comment' => $complaint->teacher_comment,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Avis et décision de l\'enseignant enregistrés avec succès.',
            'data' => new ComplaintResource($complaint->load([
                'attendanceRecord.session.assignment.subject',
                'attachments',
            ])),
        ], 200);
    }

    /**
     * 15. Télécharger une pièce jointe de réclamation en tant qu'enseignant du cours.
     */
    public function downloadAttachment(Request $request, int $complaintId, int $attachmentId): Response
    {
        $teacher = $this->getTeacher($request);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Profil enseignant introuvable pour ce compte.',
            ], 404);
        }

        $complaint = Complaint::with('attendanceRecord.session.assignment')->find($complaintId);

        if (! $complaint) {
            return response()->json([
                'success' => false,
                'message' => 'Réclamation introuvable.',
            ], 404);
        }

        // Sécurité
        if ($complaint->attendanceRecord->session->assignment->teacher_id !== $teacher->id) {
            return response()->json([
                'success' => false,
                'message' => 'Accès refusé : vous n\'êtes pas l\'enseignant responsable de ce cours.',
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
}
