<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Director\DirectorComplaintDecisionRequest;
use App\Http\Requests\Director\StoreAssignmentRequest;
use App\Http\Requests\Director\StoreClassRequest;
use App\Http\Requests\Director\StoreEnrollmentRequest;
use App\Http\Requests\Director\StoreSessionRequest;
use App\Http\Requests\Director\StoreStudentRequest;
use App\Http\Requests\Director\StoreSubjectRequest;
use App\Http\Requests\Director\StoreTeacherRequest;
use App\Http\Requests\Director\UpdateClassRequest;
use App\Http\Requests\Director\UpdateSessionRequest;
use App\Http\Requests\Director\UpdateStudentRequest;
use App\Http\Requests\Director\UpdateSubjectRequest;
use App\Http\Requests\Director\UpdateTeacherRequest;
use App\Http\Resources\AttendanceRecordResource;
use App\Http\Resources\AuditLogResource;
use App\Http\Resources\ComplaintResource;
use App\Http\Resources\SchoolClassResource;
use App\Http\Resources\SessionResource;
use App\Http\Resources\SubjectResource;
use App\Http\Resources\TeachingAssignmentResource;
use App\Http\Resources\UserResource;
use App\Models\AttendanceRecord;
use App\Models\AuditLog;
use App\Models\Complaint;
use App\Models\ComplaintAttachment;
use App\Models\Enrollment;
use App\Models\SchoolClass;
use App\Models\Session;
use App\Models\Student;
use App\Models\Subject;
use App\Models\Teacher;
use App\Models\TeachingAssignment;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\Response;

class DirectorController extends Controller
{
    // =========================================================================
    // 1. DASHBOARD DIRECTEUR & STATISTIQUES GLOBALES
    // =========================================================================

    /**
     * Tableau de bord global de la direction : métriques, ratios et statistiques.
     */
    public function dashboard(Request $request): JsonResponse
    {
        // 1. Effectifs
        $totalStudents = Student::count();
        $totalTeachers = Teacher::count();
        $totalClasses = SchoolClass::count();
        $totalSubjects = Subject::count();
        $totalAssignments = TeachingAssignment::count();

        // 2. Séances
        $allSessions = Session::all();
        $totalSessions = $allSessions->count();
        $completedSessions = $allSessions->where('status', 'EFFECTUEE')->count();
        $plannedSessions = $allSessions->where('status', 'PLANIFIEE')->count();
        $cancelledSessions = $allSessions->where('status', 'ANNULEE')->count();

        // 3. Émargements & Taux global d'assiduité
        $allRecords = AttendanceRecord::all();
        $totalRecords = $allRecords->count();
        $presentsCount = $allRecords->where('status', 'PRESENT')->count();
        $absencesCount = $allRecords->where('status', 'ABSENT')->count();
        $latesCount = $allRecords->where('status', 'RETARD')->count();
        $justifiedAbsences = $allRecords->where('status', 'ABSENT')->where('justification_status', 'JUSTIFIEE')->count();
        $pendingJustifications = $allRecords->where('justification_status', 'EN_ATTENTE')->count();

        $globalAttendanceRate = $totalRecords > 0 ? round(($presentsCount / $totalRecords) * 100, 2) : 100.0;

        // 4. Réclamations litigieuses
        $allComplaints = Complaint::all();
        $complaintsSummary = [
            'total' => $allComplaints->count(),
            'pending' => $allComplaints->where('status', 'EN_ATTENTE')->count(),
            'accepted' => $allComplaints->where('status', 'ACCEPTEE')->count(),
            'refused' => $allComplaints->where('status', 'REFUSEE')->count(),
        ];

        // 5. Statistiques détaillées par classe
        $classesStats = SchoolClass::with(['enrollments' => function ($q) {
            $q->where('status', 'ACTIF');
        }])->get()->map(function ($class) {
            $classEnrollments = $class->enrollments->pluck('student_id');
            $classSessions = Session::whereHas('assignment', function ($q) use ($class) {
                $q->where('class_id', $class->id);
            })->pluck('id');

            $records = AttendanceRecord::whereIn('session_id', $classSessions)->get();
            $total = $records->count();
            $presents = $records->where('status', 'PRESENT')->count();
            $absences = $records->where('status', 'ABSENT')->count();
            $lates = $records->where('status', 'RETARD')->count();
            $rate = $total > 0 ? round(($presents / $total) * 100, 2) : 100.0;

            return [
                'id' => $class->id,
                'name' => $class->name,
                'level' => $class->level,
                'academic_year' => $class->academic_year,
                'students_count' => $classEnrollments->count(),
                'sessions_count' => $classSessions->count(),
                'total_records' => $total,
                'presents' => $presents,
                'absences' => $absences,
                'lates' => $lates,
                'attendance_rate' => $rate,
            ];
        });

        // 6. Statistiques détaillées par matière
        $subjectsStats = Subject::with('assignments')->get()->map(function ($subject) {
            $subjectSessions = Session::whereHas('assignment', function ($q) use ($subject) {
                $q->where('subject_id', $subject->id);
            })->pluck('id');

            $records = AttendanceRecord::whereIn('session_id', $subjectSessions)->get();
            $total = $records->count();
            $presents = $records->where('status', 'PRESENT')->count();
            $absences = $records->where('status', 'ABSENT')->count();
            $lates = $records->where('status', 'RETARD')->count();
            $rate = $total > 0 ? round(($presents / $total) * 100, 2) : 100.0;

            return [
                'id' => $subject->id,
                'code' => $subject->code,
                'name' => $subject->name,
                'coefficient' => (float) $subject->coefficient,
                'sessions_count' => $subjectSessions->count(),
                'total_records' => $total,
                'presents' => $presents,
                'absences' => $absences,
                'lates' => $lates,
                'attendance_rate' => $rate,
            ];
        });

        return response()->json([
            'success' => true,
            'message' => 'Tableau de bord de direction récupéré avec succès.',
            'data' => [
                'kpis' => [
                    'total_students' => $totalStudents,
                    'total_teachers' => $totalTeachers,
                    'total_classes' => $totalClasses,
                    'total_subjects' => $totalSubjects,
                    'total_assignments' => $totalAssignments,
                    'total_sessions' => $totalSessions,
                    'completed_sessions' => $completedSessions,
                    'planned_sessions' => $plannedSessions,
                    'cancelled_sessions' => $cancelledSessions,
                ],
                'attendance' => [
                    'total_records' => $totalRecords,
                    'global_attendance_rate' => $globalAttendanceRate,
                    'presents' => $presentsCount,
                    'absences' => $absencesCount,
                    'lates' => $latesCount,
                    'justified_absences' => $justifiedAbsences,
                    'pending_justifications' => $pendingJustifications,
                ],
                'complaints' => $complaintsSummary,
                'stats_by_class' => $classesStats,
                'stats_by_subject' => $subjectsStats,
            ],
        ], 200);
    }

    // =========================================================================
    // 2. GESTION DES UTILISATEURS (ÉTUDIANTS & ENSEIGNANTS)
    // =========================================================================

    /**
     * Liste des étudiants avec recherche et filtres.
     */
    public function students(Request $request): JsonResponse
    {
        $query = Student::query()->with(['user', 'enrollments.schoolClass']);

        // Recherche par mot-clé (nom, email, matricule)
        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('student_number', 'like', "%{$search}%")
                    ->orWhereHas('user', function ($u) use ($search) {
                        $u->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%");
                    });
            });
        }

        // Filtre par classe
        if ($request->filled('class_id')) {
            $query->whereHas('enrollments', function ($q) use ($request) {
                $q->where('class_id', $request->class_id)->where('status', 'ACTIF');
            });
        }

        // Filtre par statut actif
        if ($request->has('is_active')) {
            $query->whereHas('user', function ($u) use ($request) {
                $u->where('is_active', $request->boolean('is_active'));
            });
        }

        $students = $query->orderBy('id', 'desc')->get()->map(function ($student) {
            $activeEnrollment = $student->enrollments->where('status', 'ACTIF')->first();
            return [
                'id' => $student->id,
                'user_id' => $student->user_id,
                'student_number' => $student->student_number,
                'name' => $student->user?->name,
                'email' => $student->user?->email,
                'phone' => $student->user?->phone,
                'birth_date' => $student->birth_date ? $student->birth_date->format('Y-m-d') : null,
                'is_active' => (bool) $student->user?->is_active,
                'current_class' => $activeEnrollment ? [
                    'id' => $activeEnrollment->schoolClass?->id,
                    'name' => $activeEnrollment->schoolClass?->name,
                    'level' => $activeEnrollment->schoolClass?->level,
                    'academic_year' => $activeEnrollment->academic_year,
                ] : null,
                'created_at' => $student->created_at?->toISOString(),
            ];
        });

        return response()->json([
            'success' => true,
            'message' => 'Liste des étudiants récupérée avec succès.',
            'count' => $students->count(),
            'data' => $students,
        ], 200);
    }

    /**
     * Consulter le détail d'un étudiant.
     */
    public function showStudent(Request $request, int $id): JsonResponse
    {
        $student = Student::with(['user', 'enrollments.schoolClass', 'attendanceRecords.session'])->find($id);

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Étudiant introuvable.',
            ], 404);
        }

        $records = $student->attendanceRecords;
        $total = $records->count();
        $presents = $records->where('status', 'PRESENT')->count();
        $absences = $records->where('status', 'ABSENT')->count();
        $lates = $records->where('status', 'RETARD')->count();
        $rate = $total > 0 ? round(($presents / $total) * 100, 2) : 100.0;

        return response()->json([
            'success' => true,
            'message' => 'Profil de l\'étudiant récupéré avec succès.',
            'data' => [
                'id' => $student->id,
                'student_number' => $student->student_number,
                'birth_date' => $student->birth_date ? $student->birth_date->format('Y-m-d') : null,
                'user' => new UserResource($student->user),
                'enrollments' => $student->enrollments->map(function ($e) {
                    return [
                        'id' => $e->id,
                        'class' => [
                            'id' => $e->schoolClass?->id,
                            'name' => $e->schoolClass?->name,
                            'level' => $e->schoolClass?->level,
                        ],
                        'academic_year' => $e->academic_year,
                        'status' => $e->status,
                    ];
                }),
                'attendance_summary' => [
                    'total_records' => $total,
                    'attendance_rate' => $rate,
                    'presents' => $presents,
                    'absences' => $absences,
                    'lates' => $lates,
                ],
            ],
        ], 200);
    }

    /**
     * Créer un nouvel étudiant avec compte utilisateur et inscription facultative.
     */
    public function storeStudent(StoreStudentRequest $request): JsonResponse
    {
        $user = User::create([
            'name' => $request->name,
            'email' => $request->email,
            'password' => Hash::make($request->input('password', 'password')),
            'role' => 'etudiant',
            'phone' => $request->phone,
            'is_active' => true,
        ]);

        $student = Student::create([
            'user_id' => $user->id,
            'student_number' => $request->student_number,
            'birth_date' => $request->birth_date,
        ]);

        if ($request->filled('class_id')) {
            Enrollment::create([
                'student_id' => $student->id,
                'class_id' => $request->class_id,
                'academic_year' => $request->input('academic_year', '2024-2025'),
                'status' => 'ACTIF',
            ]);
        }

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_CREATE_STUDENT',
            'entity_type' => 'Student',
            'entity_id' => $student->id,
            'old_values' => null,
            'new_values' => [
                'user_id' => $user->id,
                'name' => $user->name,
                'email' => $user->email,
                'student_number' => $student->student_number,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Étudiant créé avec succès.',
            'data' => [
                'id' => $student->id,
                'student_number' => $student->student_number,
                'user' => new UserResource($user),
            ],
        ], 201);
    }

    /**
     * Modifier les informations d'un étudiant.
     */
    public function updateStudent(UpdateStudentRequest $request, int $id): JsonResponse
    {
        $student = Student::with('user')->find($id);

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Étudiant introuvable.',
            ], 404);
        }

        $user = $student->user;
        $oldValues = [
            'name' => $user->name,
            'email' => $user->email,
            'student_number' => $student->student_number,
            'is_active' => $user->is_active,
        ];

        // Mettre à jour l'utilisateur
        if ($request->filled('name')) {
            $user->name = $request->name;
        }
        if ($request->filled('email')) {
            $user->email = $request->email;
        }
        if ($request->filled('phone')) {
            $user->phone = $request->phone;
        }
        if ($request->filled('password')) {
            $user->password = Hash::make($request->password);
        }
        if ($request->has('is_active')) {
            $user->is_active = $request->boolean('is_active');
        }
        $user->save();

        // Mettre à jour l'étudiant
        if ($request->filled('student_number')) {
            $student->student_number = $request->student_number;
        }
        if ($request->has('birth_date')) {
            $student->birth_date = $request->birth_date;
        }
        $student->save();

        // Mettre à jour l'inscription de classe si spécifiée
        if ($request->has('class_id')) {
            $classId = $request->class_id;
            if ($classId) {
                $schoolClass = SchoolClass::find($classId);
                $academicYear = $request->input('academic_year', $schoolClass?->academic_year ?? '2024-2025');
                Enrollment::where('student_id', $student->id)
                    ->where('status', 'ACTIF')
                    ->where('class_id', '!=', $classId)
                    ->update(['status' => 'ARCHIVE']);
                Enrollment::updateOrCreate(
                    [
                        'student_id' => $student->id,
                        'class_id' => $classId,
                        'academic_year' => $academicYear,
                    ],
                    [
                        'status' => 'ACTIF',
                    ]
                );
            } else {
                Enrollment::where('student_id', $student->id)->where('status', 'ACTIF')->update(['status' => 'ARCHIVE']);
            }
        }

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_UPDATE_STUDENT',
            'entity_type' => 'Student',
            'entity_id' => $student->id,
            'old_values' => $oldValues,
            'new_values' => [
                'name' => $user->name,
                'email' => $user->email,
                'student_number' => $student->student_number,
                'is_active' => $user->is_active,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Étudiant mis à jour avec succès.',
            'data' => [
                'id' => $student->id,
                'student_number' => $student->student_number,
                'birth_date' => $student->birth_date ? $student->birth_date->format('Y-m-d') : null,
                'user' => new UserResource($user),
            ],
        ], 200);
    }

    /**
     * Activer / Désactiver un étudiant.
     */
    public function toggleStudentStatus(Request $request, int $id): JsonResponse
    {
        $student = Student::with('user')->find($id);

        if (! $student || ! $student->user) {
            return response()->json([
                'success' => false,
                'message' => 'Étudiant introuvable.',
            ], 404);
        }

        $user = $student->user;
        $user->is_active = ! $user->is_active;
        $user->save();

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_TOGGLE_USER_STATUS',
            'entity_type' => 'User',
            'entity_id' => $user->id,
            'old_values' => ['is_active' => ! $user->is_active],
            'new_values' => ['is_active' => $user->is_active],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        $statusText = $user->is_active ? 'activé' : 'désactivé';

        return response()->json([
            'success' => true,
            'message' => "Le compte de l'étudiant a été {$statusText} avec succès.",
            'data' => [
                'id' => $student->id,
                'is_active' => (bool) $user->is_active,
            ],
        ], 200);
    }

    /**
     * Liste des enseignants.
     */
    public function teachers(Request $request): JsonResponse
    {
        $query = Teacher::query()->with(['user', 'assignments.subject', 'assignments.schoolClass']);

        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('teacher_number', 'like', "%{$search}%")
                    ->orWhere('specialty', 'like', "%{$search}%")
                    ->orWhereHas('user', function ($u) use ($search) {
                        $u->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%");
                    });
            });
        }

        if ($request->has('is_active')) {
            $query->whereHas('user', function ($u) use ($request) {
                $u->where('is_active', $request->boolean('is_active'));
            });
        }

        $teachers = $query->orderBy('id', 'desc')->get()->map(function ($teacher) {
            return [
                'id' => $teacher->id,
                'user_id' => $teacher->user_id,
                'teacher_number' => $teacher->teacher_number,
                'name' => $teacher->user?->name,
                'email' => $teacher->user?->email,
                'phone' => $teacher->user?->phone,
                'specialty' => $teacher->specialty,
                'is_active' => (bool) $teacher->user?->is_active,
                'assignments_count' => $teacher->assignments->count(),
                'created_at' => $teacher->created_at?->toISOString(),
            ];
        });

        return response()->json([
            'success' => true,
            'message' => 'Liste des enseignants récupérée avec succès.',
            'count' => $teachers->count(),
            'data' => $teachers,
        ], 200);
    }

    /**
     * Détail d'un enseignant.
     */
    public function showTeacher(Request $request, int $id): JsonResponse
    {
        $teacher = Teacher::with(['user', 'assignments.subject', 'assignments.schoolClass'])->find($id);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Enseignant introuvable.',
            ], 404);
        }

        return response()->json([
            'success' => true,
            'message' => 'Profil de l\'enseignant récupéré avec succès.',
            'data' => [
                'id' => $teacher->id,
                'teacher_number' => $teacher->teacher_number,
                'specialty' => $teacher->specialty,
                'user' => new UserResource($teacher->user),
                'assignments' => TeachingAssignmentResource::collection($teacher->assignments),
            ],
        ], 200);
    }

    /**
     * Créer un enseignant.
     */
    public function storeTeacher(StoreTeacherRequest $request): JsonResponse
    {
        $user = User::create([
            'name' => $request->name,
            'email' => $request->email,
            'password' => Hash::make($request->input('password', 'password')),
            'role' => 'enseignant',
            'phone' => $request->phone,
            'is_active' => true,
        ]);

        $teacher = Teacher::create([
            'user_id' => $user->id,
            'teacher_number' => $request->teacher_number,
            'specialty' => $request->specialty,
        ]);

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_CREATE_TEACHER',
            'entity_type' => 'Teacher',
            'entity_id' => $teacher->id,
            'old_values' => null,
            'new_values' => [
                'user_id' => $user->id,
                'name' => $user->name,
                'email' => $user->email,
                'teacher_number' => $teacher->teacher_number,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Enseignant créé avec succès.',
            'data' => [
                'id' => $teacher->id,
                'teacher_number' => $teacher->teacher_number,
                'specialty' => $teacher->specialty,
                'user' => new UserResource($user),
            ],
        ], 201);
    }

    /**
     * Mettre à jour un enseignant.
     */
    public function updateTeacher(UpdateTeacherRequest $request, int $id): JsonResponse
    {
        $teacher = Teacher::with('user')->find($id);

        if (! $teacher) {
            return response()->json([
                'success' => false,
                'message' => 'Enseignant introuvable.',
            ], 404);
        }

        $user = $teacher->user;
        $oldValues = [
            'name' => $user->name,
            'email' => $user->email,
            'teacher_number' => $teacher->teacher_number,
            'is_active' => $user->is_active,
        ];

        if ($request->filled('name')) {
            $user->name = $request->name;
        }
        if ($request->filled('email')) {
            $user->email = $request->email;
        }
        if ($request->filled('phone')) {
            $user->phone = $request->phone;
        }
        if ($request->filled('password')) {
            $user->password = Hash::make($request->password);
        }
        if ($request->has('is_active')) {
            $user->is_active = $request->boolean('is_active');
        }
        $user->save();

        if ($request->filled('teacher_number')) {
            $teacher->teacher_number = $request->teacher_number;
        }
        if ($request->has('specialty')) {
            $teacher->specialty = $request->specialty;
        }
        $teacher->save();

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_UPDATE_TEACHER',
            'entity_type' => 'Teacher',
            'entity_id' => $teacher->id,
            'old_values' => $oldValues,
            'new_values' => [
                'name' => $user->name,
                'email' => $user->email,
                'teacher_number' => $teacher->teacher_number,
                'is_active' => $user->is_active,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Enseignant mis à jour avec succès.',
            'data' => [
                'id' => $teacher->id,
                'teacher_number' => $teacher->teacher_number,
                'specialty' => $teacher->specialty,
                'user' => new UserResource($user),
            ],
        ], 200);
    }

    /**
     * Activer / Désactiver un enseignant.
     */
    public function toggleTeacherStatus(Request $request, int $id): JsonResponse
    {
        $teacher = Teacher::with('user')->find($id);

        if (! $teacher || ! $teacher->user) {
            return response()->json([
                'success' => false,
                'message' => 'Enseignant introuvable.',
            ], 404);
        }

        $user = $teacher->user;
        $user->is_active = ! $user->is_active;
        $user->save();

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_TOGGLE_USER_STATUS',
            'entity_type' => 'User',
            'entity_id' => $user->id,
            'old_values' => ['is_active' => ! $user->is_active],
            'new_values' => ['is_active' => $user->is_active],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        $statusText = $user->is_active ? 'activé' : 'désactivé';

        return response()->json([
            'success' => true,
            'message' => "Le compte de l'enseignant a été {$statusText} avec succès.",
            'data' => [
                'id' => $teacher->id,
                'is_active' => (bool) $user->is_active,
            ],
        ], 200);
    }

    // =========================================================================
    // 3. GESTION PÉDAGOGIQUE (MATIÈRES, CLASSES, AFFECTATIONS, SÉANCES)
    // =========================================================================

    /**
     * Liste des matières.
     */
    public function subjects(Request $request): JsonResponse
    {
        $subjects = Subject::orderBy('code')->get();

        return response()->json([
            'success' => true,
            'message' => 'Matières récupérées avec succès.',
            'count' => $subjects->count(),
            'data' => SubjectResource::collection($subjects),
        ], 200);
    }

    /**
     * Créer une matière.
     */
    public function storeSubject(StoreSubjectRequest $request): JsonResponse
    {
        $subject = Subject::create($request->validated());

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_CREATE_SUBJECT',
            'entity_type' => 'Subject',
            'entity_id' => $subject->id,
            'old_values' => null,
            'new_values' => $subject->toArray(),
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Matière créée avec succès.',
            'data' => new SubjectResource($subject),
        ], 201);
    }

    /**
     * Mettre à jour une matière.
     */
    public function updateSubject(UpdateSubjectRequest $request, int $id): JsonResponse
    {
        $subject = Subject::find($id);

        if (! $subject) {
            return response()->json([
                'success' => false,
                'message' => 'Matière introuvable.',
            ], 404);
        }

        $oldValues = $subject->toArray();
        $subject->update($request->validated());

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_UPDATE_SUBJECT',
            'entity_type' => 'Subject',
            'entity_id' => $subject->id,
            'old_values' => $oldValues,
            'new_values' => $subject->toArray(),
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Matière mise à jour avec succès.',
            'data' => new SubjectResource($subject),
        ], 200);
    }

    /**
     * Supprimer une matière (bloqué si affectée).
     */
    public function deleteSubject(Request $request, int $id): JsonResponse
    {
        $subject = Subject::find($id);

        if (! $subject) {
            return response()->json([
                'success' => false,
                'message' => 'Matière introuvable.',
            ], 404);
        }

        if ($subject->assignments()->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'Impossible de supprimer cette matière : elle est déjà rattachée à des affectations de cours.',
            ], 422);
        }

        $oldValues = $subject->toArray();
        $subject->delete();

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_DELETE_SUBJECT',
            'entity_type' => 'Subject',
            'entity_id' => $id,
            'old_values' => $oldValues,
            'new_values' => null,
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Matière supprimée avec succès.',
        ], 200);
    }

    /**
     * Liste des classes.
     */
    public function classes(Request $request): JsonResponse
    {
        $classes = SchoolClass::orderBy('name')->get();

        return response()->json([
            'success' => true,
            'message' => 'Classes récupérées avec succès.',
            'count' => $classes->count(),
            'data' => SchoolClassResource::collection($classes),
        ], 200);
    }

    /**
     * Détail d'une classe avec liste des étudiants et affectations.
     */
    public function showClass(Request $request, int $id): JsonResponse
    {
        $class = SchoolClass::with([
            'enrollments' => function ($q) {
                $q->where('status', 'ACTIF')->with('student.user');
            },
            'assignments.teacher.user',
            'assignments.subject',
        ])->find($id);

        if (! $class) {
            return response()->json([
                'success' => false,
                'message' => 'Classe introuvable.',
            ], 404);
        }

        $students = $class->enrollments->map(function ($enrollment) {
            return [
                'enrollment_id' => $enrollment->id,
                'id' => $enrollment->student_id,
                'student_id' => $enrollment->student_id,
                'student_number' => $enrollment->student?->student_number,
                'name' => $enrollment->student?->user?->name,
                'email' => $enrollment->student?->user?->email,
                'phone' => $enrollment->student?->user?->phone,
                'academic_year' => $enrollment->academic_year,
                'status' => $enrollment->status,
            ];
        })->values();

        return response()->json([
            'success' => true,
            'message' => 'Détails de la classe récupérés avec succès.',
            'data' => [
                'class' => new SchoolClassResource($class),
                'students' => $students,
                'assignments' => TeachingAssignmentResource::collection($class->assignments),
            ],
        ], 200);
    }

    /**
     * Créer une classe.
     */
    public function storeClass(StoreClassRequest $request): JsonResponse
    {
        $class = SchoolClass::create($request->validated());

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_CREATE_CLASS',
            'entity_type' => 'SchoolClass',
            'entity_id' => $class->id,
            'old_values' => null,
            'new_values' => $class->toArray(),
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Classe créée avec succès.',
            'data' => new SchoolClassResource($class),
        ], 201);
    }

    /**
     * Modifier une classe.
     */
    public function updateClass(UpdateClassRequest $request, int $id): JsonResponse
    {
        $class = SchoolClass::find($id);

        if (! $class) {
            return response()->json([
                'success' => false,
                'message' => 'Classe introuvable.',
            ], 404);
        }

        $oldValues = $class->toArray();
        $class->update($request->validated());

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_UPDATE_CLASS',
            'entity_type' => 'SchoolClass',
            'entity_id' => $class->id,
            'old_values' => $oldValues,
            'new_values' => $class->toArray(),
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Classe mise à jour avec succès.',
            'data' => new SchoolClassResource($class),
        ], 200);
    }

    /**
     * Supprimer une classe (bloqué si étudiants ou cours assignés).
     */
    public function deleteClass(Request $request, int $id): JsonResponse
    {
        $class = SchoolClass::find($id);

        if (! $class) {
            return response()->json([
                'success' => false,
                'message' => 'Classe introuvable.',
            ], 404);
        }

        if ($class->enrollments()->where('status', 'ACTIF')->exists() || $class->assignments()->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'Impossible de supprimer cette classe : des étudiants y sont inscrits ou des cours y sont affectés.',
            ], 422);
        }

        $oldValues = $class->toArray();
        $class->delete();

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_DELETE_CLASS',
            'entity_type' => 'SchoolClass',
            'entity_id' => $id,
            'old_values' => $oldValues,
            'new_values' => null,
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Classe supprimée avec succès.',
        ], 200);
    }

    /**
     * Inscrire un étudiant dans une classe (archive automatiquement l'ancienne classe active sur la même année).
     */
    public function enrollStudent(StoreEnrollmentRequest $request): JsonResponse
    {
        $schoolClass = SchoolClass::find($request->class_id);
        $academicYear = $request->input('academic_year', $schoolClass?->academic_year ?? '2024-2025');
        $status = $request->input('status', 'ACTIF');

        $enrollment = DB::transaction(function () use ($request, $academicYear, $status) {
            if ($status === 'ACTIF') {
                Enrollment::where('student_id', $request->student_id)
                    ->where('academic_year', $academicYear)
                    ->where('status', 'ACTIF')
                    ->where('class_id', '!=', $request->class_id)
                    ->update(['status' => 'ARCHIVE']);
            }

            return Enrollment::updateOrCreate(
                [
                    'student_id' => $request->student_id,
                    'class_id' => $request->class_id,
                    'academic_year' => $academicYear,
                ],
                [
                    'status' => $status,
                ]
            );
        });

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_ENROLL_STUDENT',
            'entity_type' => 'Enrollment',
            'entity_id' => $enrollment->id,
            'old_values' => null,
            'new_values' => $enrollment->toArray(),
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Inscription de l\'étudiant enregistrée avec succès.',
            'data' => [
                'id' => $enrollment->id,
                'student_id' => $enrollment->student_id,
                'class_id' => $enrollment->class_id,
                'academic_year' => $enrollment->academic_year,
                'status' => $enrollment->status,
            ],
        ], 200);
    }

    /**
     * Désinscrire ou retirer un étudiant d'une classe via l'ID d'inscription.
     */
    public function removeEnrollment(Request $request, int $id): JsonResponse
    {
        $enrollment = Enrollment::find($id);

        if (! $enrollment) {
            return response()->json([
                'success' => false,
                'message' => 'Inscription introuvable.',
            ], 404);
        }

        $oldValues = $enrollment->toArray();
        $enrollment->delete();

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_REMOVE_ENROLLMENT',
            'entity_type' => 'Enrollment',
            'entity_id' => $id,
            'old_values' => $oldValues,
            'new_values' => null,
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Inscription retirée avec succès.',
        ], 200);
    }

    /**
     * Liste dédiée des étudiants activement inscrits dans une classe.
     * GET /api/director/classes/{id}/students
     */
    public function classStudents(Request $request, int $id): JsonResponse
    {
        $schoolClass = SchoolClass::find($id);

        if (! $schoolClass) {
            return response()->json([
                'success' => false,
                'message' => 'Classe introuvable.',
            ], 404);
        }

        $query = Enrollment::where('class_id', $id)
            ->where('status', 'ACTIF')
            ->with(['student.user']);

        if ($request->filled('search')) {
            $search = $request->search;
            $query->whereHas('student', function ($s) use ($search) {
                $s->where('student_number', 'like', "%{$search}%")
                    ->orWhereHas('user', function ($u) use ($search) {
                        $u->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%");
                    });
            });
        }

        $students = $query->orderBy('id', 'desc')->get()->map(function ($enrollment) {
            return [
                'enrollment_id' => $enrollment->id,
                'id' => $enrollment->student_id,
                'student_id' => $enrollment->student_id,
                'student_number' => $enrollment->student?->student_number,
                'name' => $enrollment->student?->user?->name,
                'email' => $enrollment->student?->user?->email,
                'phone' => $enrollment->student?->user?->phone,
                'academic_year' => $enrollment->academic_year,
                'status' => $enrollment->status,
                'enrolled_at' => $enrollment->created_at?->toISOString(),
            ];
        })->values();

        return response()->json([
            'success' => true,
            'message' => 'Liste des étudiants de la classe récupérée avec succès.',
            'class' => new SchoolClassResource($schoolClass),
            'count' => $students->count(),
            'data' => $students,
        ], 200);
    }

    /**
     * Liste des étudiants non encore affectés (globalement ou par rapport à une classe cible).
     * GET /api/director/students/unassigned
     */
    public function unassignedStudents(Request $request): JsonResponse
    {
        $query = Student::query()->with(['user', 'enrollments.schoolClass']);

        // Filtre par classe cible ou étudiants sans aucune classe active
        $onlyWithoutClass = $request->boolean('only_without_class', false);
        if ($request->filled('class_id') && ! $onlyWithoutClass) {
            $targetClassId = (int) $request->class_id;
            // Exclure uniquement les étudiants déjà activement inscrits dans cette classe cible
            $query->whereDoesntHave('enrollments', function ($q) use ($targetClassId) {
                $q->where('class_id', $targetClassId)->where('status', 'ACTIF');
            });
        } else {
            // Étudiants n'ayant aucune inscription active dans aucune classe
            $query->whereDoesntHave('enrollments', function ($q) {
                $q->where('status', 'ACTIF');
            });
        }

        // Recherche par nom, email ou matricule
        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('student_number', 'like', "%{$search}%")
                    ->orWhereHas('user', function ($u) use ($search) {
                        $u->where('name', 'like', "%{$search}%")
                            ->orWhere('email', 'like', "%{$search}%");
                    });
            });
        }

        // Par défaut ne proposer que les comptes étudiants actifs
        if ($request->has('is_active')) {
            $query->whereHas('user', function ($u) use ($request) {
                $u->where('is_active', $request->boolean('is_active'));
            });
        }

        $students = $query->orderBy('id', 'desc')->get()->map(function ($student) {
            $activeEnrollment = $student->enrollments->where('status', 'ACTIF')->first();
            return [
                'id' => $student->id,
                'user_id' => $student->user_id,
                'student_number' => $student->student_number,
                'name' => $student->user?->name,
                'email' => $student->user?->email,
                'phone' => $student->user?->phone,
                'is_active' => (bool) $student->user?->is_active,
                'current_class' => $activeEnrollment ? [
                    'id' => $activeEnrollment->schoolClass?->id,
                    'name' => $activeEnrollment->schoolClass?->name,
                    'level' => $activeEnrollment->schoolClass?->level,
                    'academic_year' => $activeEnrollment->academic_year,
                ] : null,
            ];
        })->values();

        return response()->json([
            'success' => true,
            'message' => 'Liste des étudiants disponibles récupérée avec succès.',
            'count' => $students->count(),
            'data' => $students,
        ], 200);
    }

    /**
     * Affecter un ou plusieurs étudiants dans une classe (avec transaction SQL et prévention des doublons).
     * POST /api/director/classes/{id}/students  (alias: /classes/{id}/enroll-students)
     */
    public function enrollMultipleStudents(Request $request, int $id): JsonResponse
    {
        $schoolClass = SchoolClass::find($id);

        if (! $schoolClass) {
            return response()->json([
                'success' => false,
                'message' => 'Classe introuvable.',
            ], 404);
        }

        // Accepter student_ids (tableau) ou student_id (unitaire)
        if ($request->filled('student_id') && ! $request->has('student_ids')) {
            $request->merge(['student_ids' => [(int) $request->student_id]]);
        }

        $validated = $request->validate([
            'student_ids' => ['required', 'array', 'min:1'],
            'student_ids.*' => ['integer', 'exists:students,id'],
            'academic_year' => ['nullable', 'string', 'max:20'],
        ], [
            'student_ids.required' => 'Veuillez sélectionner au moins un étudiant à affecter.',
            'student_ids.min' => 'Veuillez sélectionner au moins un étudiant à affecter.',
            'student_ids.*.exists' => 'Un ou plusieurs étudiants sélectionnés sont introuvables.',
        ]);

        $academicYear = $request->input('academic_year', $schoolClass->academic_year ?? '2024-2025');
        $uniqueIds = array_values(array_unique(array_map('intval', $validated['student_ids'])));

        $result = DB::transaction(function () use ($uniqueIds, $id, $academicYear) {
            $assignedCount = 0;
            $alreadyEnrolledCount = 0;

            foreach ($uniqueIds as $studentId) {
                $alreadyActive = Enrollment::where('student_id', $studentId)
                    ->where('class_id', $id)
                    ->where('academic_year', $academicYear)
                    ->where('status', 'ACTIF')
                    ->exists();

                if ($alreadyActive) {
                    $alreadyEnrolledCount++;
                    continue;
                }

                // Archiver une éventuelle ancienne classe active sur la même année académique
                Enrollment::where('student_id', $studentId)
                    ->where('academic_year', $academicYear)
                    ->where('status', 'ACTIF')
                    ->where('class_id', '!=', $id)
                    ->update(['status' => 'ARCHIVE']);

                Enrollment::updateOrCreate(
                    [
                        'student_id' => $studentId,
                        'class_id' => $id,
                        'academic_year' => $academicYear,
                    ],
                    [
                        'status' => 'ACTIF',
                    ]
                );

                $assignedCount++;
            }

            return [
                'assigned_count' => $assignedCount,
                'already_enrolled_count' => $alreadyEnrolledCount,
            ];
        });

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_BULK_ENROLL_STUDENTS',
            'entity_type' => 'SchoolClass',
            'entity_id' => $id,
            'old_values' => null,
            'new_values' => [
                'class_id' => $id,
                'student_ids' => $uniqueIds,
                'assigned_count' => $result['assigned_count'],
                'already_enrolled_count' => $result['already_enrolled_count'],
                'academic_year' => $academicYear,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        $activeCount = $schoolClass->enrollments()->where('status', 'ACTIF')->count();
        $assigned = $result['assigned_count'];
        $skipped = $result['already_enrolled_count'];

        $message = $assigned > 0
            ? "{$assigned} étudiant(s) inscrit(s) avec succès dans la classe {$schoolClass->name}."
            : "Aucun nouvel étudiant ajouté : tous les étudiants sélectionnés sont déjà inscrits dans la classe {$schoolClass->name}.";
        if ($assigned > 0 && $skipped > 0) {
            $message .= " ({$skipped} déjà inscrit(s) ignoré(s)).";
        }

        return response()->json([
            'success' => true,
            'message' => $message,
            'data' => [
                'assigned_count' => $assigned,
                'already_enrolled_count' => $skipped,
                'active_students_count' => $activeCount,
                'class' => new SchoolClassResource($schoolClass->fresh()),
            ],
        ], 200);
    }

    /**
     * Transférer ou modifier la classe d'un étudiant.
     * PUT /api/director/students/{id}/class
     */
    public function transferStudentClass(Request $request, int $id): JsonResponse
    {
        $student = Student::with('user')->find($id);

        if (! $student) {
            return response()->json([
                'success' => false,
                'message' => 'Étudiant introuvable.',
            ], 404);
        }

        $validated = $request->validate([
            'class_id' => ['required', 'integer', 'exists:classes,id'],
            'academic_year' => ['nullable', 'string', 'max:20'],
        ], [
            'class_id.required' => 'La classe de destination est obligatoire.',
            'class_id.exists' => 'La classe de destination sélectionnée n\'existe pas.',
        ]);

        $targetClass = SchoolClass::find($validated['class_id']);
        $academicYear = $request->input('academic_year', $targetClass->academic_year ?? '2024-2025');

        $previousEnrollment = Enrollment::where('student_id', $student->id)
            ->where('status', 'ACTIF')
            ->with('schoolClass')
            ->first();

        $enrollment = DB::transaction(function () use ($student, $targetClass, $academicYear) {
            // Archiver toute inscription active précédente sur la même année ou classe différente
            Enrollment::where('student_id', $student->id)
                ->where('status', 'ACTIF')
                ->where('class_id', '!=', $targetClass->id)
                ->update(['status' => 'ARCHIVE']);

            return Enrollment::updateOrCreate(
                [
                    'student_id' => $student->id,
                    'class_id' => $targetClass->id,
                    'academic_year' => $academicYear,
                ],
                [
                    'status' => 'ACTIF',
                ]
            );
        });

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_TRANSFER_STUDENT_CLASS',
            'entity_type' => 'Enrollment',
            'entity_id' => $enrollment->id,
            'old_values' => $previousEnrollment ? [
                'class_id' => $previousEnrollment->class_id,
                'class_name' => $previousEnrollment->schoolClass?->name,
            ] : null,
            'new_values' => [
                'student_id' => $student->id,
                'class_id' => $targetClass->id,
                'class_name' => $targetClass->name,
                'academic_year' => $academicYear,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => "L'étudiant {$student->user?->name} a été affecté à la classe {$targetClass->name}.",
            'data' => [
                'enrollment_id' => $enrollment->id,
                'student_id' => $student->id,
                'class' => new SchoolClassResource($targetClass->fresh()),
                'academic_year' => $enrollment->academic_year,
                'status' => $enrollment->status,
            ],
        ], 200);
    }

    /**
     * Retirer un étudiant d'une classe spécifique.
     * DELETE /api/director/classes/{id}/students/{studentId}
     */
    public function removeStudentFromClass(Request $request, int $id, int $studentId): JsonResponse
    {
        $schoolClass = SchoolClass::find($id);

        if (! $schoolClass) {
            return response()->json([
                'success' => false,
                'message' => 'Classe introuvable.',
            ], 404);
        }

        $enrollments = Enrollment::where('class_id', $id)
            ->where('student_id', $studentId)
            ->where('status', 'ACTIF')
            ->get();

        if ($enrollments->isEmpty()) {
            return response()->json([
                'success' => false,
                'message' => 'Cet étudiant n\'est pas activement inscrit dans cette classe.',
            ], 404);
        }

        $oldValues = $enrollments->toArray();

        DB::transaction(function () use ($enrollments) {
            foreach ($enrollments as $enrollment) {
                $enrollment->delete();
            }
        });

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_REMOVE_STUDENT_FROM_CLASS',
            'entity_type' => 'SchoolClass',
            'entity_id' => $id,
            'old_values' => $oldValues,
            'new_values' => ['student_id' => $studentId, 'removed' => true],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Étudiant retiré de la classe avec succès.',
            'data' => [
                'class_id' => $id,
                'student_id' => $studentId,
                'active_students_count' => $schoolClass->enrollments()->where('status', 'ACTIF')->count(),
            ],
        ], 200);
    }

    /**
     * Liste des affectations de cours.
     */
    public function assignments(Request $request): JsonResponse
    {
        $query = TeachingAssignment::with(['teacher.user', 'subject', 'schoolClass']);

        if ($request->filled('teacher_id')) {
            $query->where('teacher_id', $request->teacher_id);
        }
        if ($request->filled('class_id')) {
            $query->where('class_id', $request->class_id);
        }
        if ($request->filled('subject_id')) {
            $query->where('subject_id', $request->subject_id);
        }

        $assignments = $query->get();

        return response()->json([
            'success' => true,
            'message' => 'Affectations d\'enseignement récupérées avec succès.',
            'count' => $assignments->count(),
            'data' => TeachingAssignmentResource::collection($assignments),
        ], 200);
    }

    /**
     * Créer une affectation d'enseignement (associer Enseignant + Matière + Classe).
     */
    public function storeAssignment(StoreAssignmentRequest $request): JsonResponse
    {
        // Éviter les doublons exacts
        $existing = TeachingAssignment::where('teacher_id', $request->teacher_id)
            ->where('subject_id', $request->subject_id)
            ->where('class_id', $request->class_id)
            ->where('academic_year', $request->academic_year)
            ->first();

        if ($existing) {
            return response()->json([
                'success' => false,
                'message' => 'Cette affectation d\'enseignement existe déjà pour cette année académique.',
            ], 422);
        }

        $assignment = TeachingAssignment::create($request->validated());

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_CREATE_ASSIGNMENT',
            'entity_type' => 'TeachingAssignment',
            'entity_id' => $assignment->id,
            'old_values' => null,
            'new_values' => $assignment->toArray(),
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Affectation d\'enseignement créée avec succès.',
            'data' => new TeachingAssignmentResource($assignment->load(['subject', 'schoolClass', 'teacher.user'])),
        ], 201);
    }

    /**
     * Supprimer une affectation d'enseignement (bloqué si des séances existent).
     */
    public function deleteAssignment(Request $request, int $id): JsonResponse
    {
        $assignment = TeachingAssignment::find($id);

        if (! $assignment) {
            return response()->json([
                'success' => false,
                'message' => 'Affectation introuvable.',
            ], 404);
        }

        if ($assignment->sessions()->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'Impossible de supprimer cette affectation : des séances de cours y sont déjà planifiées.',
            ], 422);
        }

        $oldValues = $assignment->toArray();
        $assignment->delete();

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_DELETE_ASSIGNMENT',
            'entity_type' => 'TeachingAssignment',
            'entity_id' => $id,
            'old_values' => $oldValues,
            'new_values' => null,
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Affectation d\'enseignement supprimée avec succès.',
        ], 200);
    }

    /**
     * Liste complète des séances de l'établissement avec filtres.
     */
    public function sessions(Request $request): JsonResponse
    {
        $query = Session::with(['assignment.subject', 'assignment.schoolClass', 'assignment.teacher.user']);

        if ($request->filled('date')) {
            $query->whereDate('session_date', $request->date);
        }
        if ($request->filled('start_date')) {
            $query->whereDate('session_date', '>=', $request->start_date);
        }
        if ($request->filled('end_date')) {
            $query->whereDate('session_date', '<=', $request->end_date);
        }
        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }
        if ($request->filled('class_id')) {
            $query->whereHas('assignment', function ($q) use ($request) {
                $q->where('class_id', $request->class_id);
            });
        }
        if ($request->filled('teacher_id')) {
            $query->whereHas('assignment', function ($q) use ($request) {
                $q->where('teacher_id', $request->teacher_id);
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
     * Détail d'une séance.
     */
    public function showSession(Request $request, int $id): JsonResponse
    {
        $session = Session::with(['assignment.subject', 'assignment.schoolClass', 'assignment.teacher.user', 'attendanceRecords.student.user'])->find($id);

        if (! $session) {
            return response()->json([
                'success' => false,
                'message' => 'Séance introuvable.',
            ], 404);
        }

        $records = $session->attendanceRecords;

        return response()->json([
            'success' => true,
            'message' => 'Détails de la séance récupérés avec succès.',
            'data' => [
                'session' => new SessionResource($session),
                'metrics' => [
                    'recorded_count' => $records->count(),
                    'presents_count' => $records->where('status', 'PRESENT')->count(),
                    'absences_count' => $records->where('status', 'ABSENT')->count(),
                    'lates_count' => $records->where('status', 'RETARD')->count(),
                ],
                'attendance_records' => AttendanceRecordResource::collection($records),
            ],
        ], 200);
    }

    /**
     * Vérifier les conflits d'horaires pour une classe et un enseignant.
     */
    protected function checkSessionConflicts(int $classId, int $teacherId, string $sessionDate, string $startTime, string $endTime, ?int $excludeSessionId = null): ?JsonResponse
    {
        // 1. Conflit classe : deux séances ne peuvent pas se chevaucher pour la même classe
        $classConflict = Session::where('session_date', $sessionDate)
            ->where('status', '!=', 'ANNULEE')
            ->when($excludeSessionId, fn($q) => $q->where('id', '!=', $excludeSessionId))
            ->whereHas('assignment', fn($q) => $q->where('class_id', $classId))
            ->where(function ($q) use ($startTime, $endTime) {
                $q->where('start_time', '<', $endTime)
                    ->where('end_time', '>', $startTime);
            })
            ->with(['assignment.subject', 'assignment.schoolClass'])
            ->first();

        if ($classConflict) {
            $cStart = substr($classConflict->start_time, 0, 5);
            $cEnd = substr($classConflict->end_time, 0, 5);
            $subjectName = $classConflict->assignment?->subject?->name ?? 'un autre cours';
            $className = $classConflict->assignment?->schoolClass?->name ?? 'la classe';
            return response()->json([
                'success' => false,
                'message' => "Conflit d'horaire pour la classe {$className} : un cours de {$subjectName} est déjà planifié le {$sessionDate} de {$cStart} à {$cEnd}.",
                'errors' => [
                    'session_date' => ["La classe {$className} a déjà un cours sur ce créneau horaire ({$cStart} - {$cEnd})."],
                ],
            ], 422);
        }

        // 2. Conflit enseignant : un enseignant ne peut pas avoir deux séances qui se chevauchent
        $teacherConflict = Session::where('session_date', $sessionDate)
            ->where('status', '!=', 'ANNULEE')
            ->when($excludeSessionId, fn($q) => $q->where('id', '!=', $excludeSessionId))
            ->whereHas('assignment', fn($q) => $q->where('teacher_id', $teacherId))
            ->where(function ($q) use ($startTime, $endTime) {
                $q->where('start_time', '<', $endTime)
                    ->where('end_time', '>', $startTime);
            })
            ->with(['assignment.schoolClass', 'assignment.teacher.user'])
            ->first();

        if ($teacherConflict) {
            $tStart = substr($teacherConflict->start_time, 0, 5);
            $tEnd = substr($teacherConflict->end_time, 0, 5);
            $teacherName = $teacherConflict->assignment?->teacher?->user?->name ?? 'L\'enseignant';
            $targetClass = $teacherConflict->assignment?->schoolClass?->name ?? 'une autre classe';
            return response()->json([
                'success' => false,
                'message' => "Conflit d'horaire pour l'enseignant {$teacherName} : déjà affecté(e) à la classe {$targetClass} le {$sessionDate} de {$tStart} à {$tEnd}.",
                'errors' => [
                    'teacher_id' => ["Cet enseignant est déjà engagé sur un autre cours sur ce créneau ({$tStart} - {$tEnd})."],
                ],
            ], 422);
        }

        return null;
    }

    /**
     * Créer une nouvelle séance de cours.
     */
    public function storeSession(StoreSessionRequest $request): JsonResponse
    {
        // Résoudre ou créer l'affectation pédagogique
        $assignmentId = $request->teaching_assignment_id;
        if (! $assignmentId) {
            $schoolClass = SchoolClass::find($request->class_id);
            $academicYear = $request->input('academic_year', $schoolClass?->academic_year ?? '2024-2025');
            $assignment = TeachingAssignment::firstOrCreate(
                [
                    'teacher_id' => $request->teacher_id,
                    'subject_id' => $request->subject_id,
                    'class_id' => $request->class_id,
                    'academic_year' => $academicYear,
                ]
            );
            $assignmentId = $assignment->id;
        } else {
            $assignment = TeachingAssignment::find($assignmentId);
        }

        $startTime = strlen($request->start_time) === 5 ? $request->start_time . ':00' : $request->start_time;
        $endTime = strlen($request->end_time) === 5 ? $request->end_time . ':00' : $request->end_time;
        $repeatWeeks = max(1, min(30, (int) $request->input('repeat_weeks', 1)));

        // Construire toutes les dates cibles (+0 semaine, +1 semaine, ...)
        $baseDate = \Carbon\Carbon::parse($request->session_date);
        $targetDates = [];
        for ($w = 0; $w < $repeatWeeks; $w++) {
            $targetDates[] = $baseDate->copy()->addWeeks($w)->format('Y-m-d');
        }

        // Contrôle préalable des conflits d'horaires sur TOUTES les semaines demandées
        foreach ($targetDates as $targetDate) {
            $conflict = $this->checkSessionConflicts(
                $assignment->class_id,
                $assignment->teacher_id,
                $targetDate,
                $startTime,
                $endTime
            );
            if ($conflict) {
                return $conflict;
            }
        }

        $createdSessions = DB::transaction(function () use ($targetDates, $assignmentId, $startTime, $endTime, $request) {
            $list = [];
            foreach ($targetDates as $targetDate) {
                $list[] = Session::create([
                    'teaching_assignment_id' => $assignmentId,
                    'session_date' => $targetDate,
                    'start_time' => $startTime,
                    'end_time' => $endTime,
                    'room' => $request->room,
                    'status' => $request->input('status', 'PLANIFIEE'),
                ]);
            }
            return $list;
        });

        $session = $createdSessions[0];

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => $repeatWeeks > 1 ? 'DIRECTOR_CREATE_RECURRING_SESSIONS' : 'DIRECTOR_CREATE_SESSION',
            'entity_type' => 'Session',
            'entity_id' => $session->id,
            'old_values' => null,
            'new_values' => array_merge($session->toArray(), ['repeat_weeks' => $repeatWeeks]),
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        $message = $repeatWeeks > 1
            ? "{$repeatWeeks} séances hebdomadaires planifiées avec succès (chaque semaine à partir du {$targetDates[0]})."
            : 'Séance de cours planifiée avec succès.';

        return response()->json([
            'success' => true,
            'message' => $message,
            'created_count' => count($createdSessions),
            'data' => new SessionResource($session->load(['assignment.subject', 'assignment.schoolClass', 'assignment.teacher.user'])),
        ], 201);
    }

    /**
     * Modifier une séance.
     */
    public function updateSession(UpdateSessionRequest $request, int $id): JsonResponse
    {
        $session = Session::with('assignment')->find($id);

        if (! $session) {
            return response()->json([
                'success' => false,
                'message' => 'Séance introuvable.',
            ], 404);
        }

        $oldValues = $session->toArray();
        $data = $request->validated();

        $assignmentId = $request->teaching_assignment_id ?? $session->teaching_assignment_id;
        if ($request->filled('class_id') || $request->filled('subject_id') || $request->filled('teacher_id')) {
            $classId = $request->input('class_id', $session->assignment?->class_id);
            $subjectId = $request->input('subject_id', $session->assignment?->subject_id);
            $teacherId = $request->input('teacher_id', $session->assignment?->teacher_id);
            $schoolClass = SchoolClass::find($classId);
            $academicYear = $request->input('academic_year', $schoolClass?->academic_year ?? '2024-2025');

            $assignment = TeachingAssignment::firstOrCreate([
                'teacher_id' => $teacherId,
                'subject_id' => $subjectId,
                'class_id' => $classId,
                'academic_year' => $academicYear,
            ]);
            $assignmentId = $assignment->id;
            $data['teaching_assignment_id'] = $assignmentId;
        } else {
            $assignment = TeachingAssignment::find($assignmentId);
        }

        $sessionDate = $request->input('session_date', $session->session_date ? $session->session_date->format('Y-m-d') : null);
        $startTime = $request->filled('start_time') ? (strlen($request->start_time) === 5 ? $request->start_time . ':00' : $request->start_time) : $session->start_time;
        $endTime = $request->filled('end_time') ? (strlen($request->end_time) === 5 ? $request->end_time . ':00' : $request->end_time) : $session->end_time;

        if (strcmp($endTime, $startTime) <= 0) {
            return response()->json([
                'success' => false,
                'message' => 'L\'heure de fin doit être postérieure à l\'heure de début.',
            ], 422);
        }

        // Vérification des conflits en excluant la séance actuelle ($id)
        if ($assignment) {
            $conflict = $this->checkSessionConflicts(
                $assignment->class_id,
                $assignment->teacher_id,
                $sessionDate,
                $startTime,
                $endTime,
                $id
            );
            if ($conflict) {
                return $conflict;
            }
        }

        $data['start_time'] = $startTime;
        $data['end_time'] = $endTime;
        $session->update($data);

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_UPDATE_SESSION',
            'entity_type' => 'Session',
            'entity_id' => $session->id,
            'old_values' => $oldValues,
            'new_values' => $session->toArray(),
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Séance mise à jour avec succès.',
            'data' => new SessionResource($session->load(['assignment.subject', 'assignment.schoolClass', 'assignment.teacher.user'])),
        ], 200);
    }

    /**
     * Supprimer une séance de cours.
     */
    public function deleteSession(Request $request, int $id): JsonResponse
    {
        $session = Session::with('attendanceRecords')->find($id);

        if (! $session) {
            return response()->json([
                'success' => false,
                'message' => 'Séance introuvable.',
            ], 404);
        }

        if ($session->attendanceRecords()->exists()) {
            return response()->json([
                'success' => false,
                'message' => 'Impossible de supprimer cette séance : des enregistrements d\'appel y sont déjà associés. Vous pouvez plutôt l\'annuler.',
            ], 422);
        }

        $oldValues = $session->toArray();
        $session->delete();

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_DELETE_SESSION',
            'entity_type' => 'Session',
            'entity_id' => $id,
            'old_values' => $oldValues,
            'new_values' => null,
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Séance supprimée avec succès.',
        ], 200);
    }

    /**
     * Annuler une séance de cours.
     */
    public function cancelSession(Request $request, int $id): JsonResponse
    {
        $session = Session::find($id);

        if (! $session) {
            return response()->json([
                'success' => false,
                'message' => 'Séance introuvable.',
            ], 404);
        }

        $oldStatus = $session->status;
        $session->update(['status' => 'ANNULEE']);

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_CANCEL_SESSION',
            'entity_type' => 'Session',
            'entity_id' => $session->id,
            'old_values' => ['status' => $oldStatus],
            'new_values' => ['status' => 'ANNULEE'],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'La séance a été annulée avec succès.',
            'data' => new SessionResource($session->load(['assignment.subject', 'assignment.schoolClass', 'assignment.teacher.user'])),
        ], 200);
    }

    /**
     * Consultation des emplois du temps de l'établissement (filtres multiples).
     */
    public function timetable(Request $request): JsonResponse
    {
        $query = Session::with(['assignment.subject', 'assignment.schoolClass', 'assignment.teacher.user']);

        if ($request->filled('start_date')) {
            $query->whereDate('session_date', '>=', $request->start_date);
        }
        if ($request->filled('end_date')) {
            $query->whereDate('session_date', '<=', $request->end_date);
        }
        if ($request->filled('class_id')) {
            $query->whereHas('assignment', function ($q) use ($request) {
                $q->where('class_id', $request->class_id);
            });
        }
        if ($request->filled('teacher_id')) {
            $query->whereHas('assignment', function ($q) use ($request) {
                $q->where('teacher_id', $request->teacher_id);
            });
        }
        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        $sessions = $query->orderBy('session_date', 'asc')
            ->orderBy('start_time', 'asc')
            ->get();

        return response()->json([
            'success' => true,
            'message' => 'Emploi du temps global récupéré avec succès.',
            'count' => $sessions->count(),
            'data' => SessionResource::collection($sessions),
        ], 200);
    }

    /**
     * Dupliquer toutes les séances d'une semaine vers la semaine suivante (+7 jours)
     * en respectant le contrôle des conflits.
     * POST /api/director/timetable/duplicate-week
     */
    public function duplicateWeek(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'source_week_start' => ['required', 'date'],
            'weeks_count' => ['nullable', 'integer', 'min:1', 'max:12'],
            'class_id' => ['nullable', 'integer', 'exists:classes,id'],
            'teacher_id' => ['nullable', 'integer', 'exists:teachers,id'],
        ]);

        $sourceStart = \Carbon\Carbon::parse($validated['source_week_start'])->startOfDay();
        $sourceEnd = $sourceStart->copy()->addDays(6);
        $weeksCount = max(1, min(12, (int) ($validated['weeks_count'] ?? 1)));

        $query = Session::with('assignment')
            ->whereDate('session_date', '>=', $sourceStart->format('Y-m-d'))
            ->whereDate('session_date', '<=', $sourceEnd->format('Y-m-d'))
            ->where('status', '!=', 'ANNULEE');

        if (! empty($validated['class_id'])) {
            $query->whereHas('assignment', fn($q) => $q->where('class_id', $validated['class_id']));
        }
        if (! empty($validated['teacher_id'])) {
            $query->whereHas('assignment', fn($q) => $q->where('teacher_id', $validated['teacher_id']));
        }

        $sourceSessions = $query->orderBy('session_date')->orderBy('start_time')->get();

        if ($sourceSessions->isEmpty()) {
            return response()->json([
                'success' => false,
                'message' => 'Aucune séance active trouvée sur la semaine sélectionnée à dupliquer.',
            ], 422);
        }

        $stats = DB::transaction(function () use ($sourceSessions, $weeksCount) {
            $created = 0;
            $skipped = 0;

            for ($w = 1; $w <= $weeksCount; $w++) {
                foreach ($sourceSessions as $src) {
                    if (! $src->assignment) {
                        $skipped++;
                        continue;
                    }

                    $targetDate = \Carbon\Carbon::parse($src->session_date)->addWeeks($w)->format('Y-m-d');
                    $conflict = $this->checkSessionConflicts(
                        $src->assignment->class_id,
                        $src->assignment->teacher_id,
                        $targetDate,
                        $src->start_time,
                        $src->end_time
                    );

                    if ($conflict) {
                        $skipped++;
                        continue;
                    }

                    Session::create([
                        'teaching_assignment_id' => $src->teaching_assignment_id,
                        'session_date' => $targetDate,
                        'start_time' => $src->start_time,
                        'end_time' => $src->end_time,
                        'room' => $src->room,
                        'status' => 'PLANIFIEE',
                    ]);
                    $created++;
                }
            }

            return ['created' => $created, 'skipped' => $skipped];
        });

        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_DUPLICATE_TIMETABLE_WEEK',
            'entity_type' => 'Session',
            'entity_id' => 0,
            'old_values' => null,
            'new_values' => [
                'source_week_start' => $sourceStart->format('Y-m-d'),
                'weeks_count' => $weeksCount,
                'created_count' => $stats['created'],
                'skipped_count' => $stats['skipped'],
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        $msg = $stats['created'] > 0
            ? "{$stats['created']} séance(s) dupliquée(s) avec succès sur les {$weeksCount} semaine(s) suivante(s)."
            : 'Aucune nouvelle séance créée (tous les créneaux cibles étaient déjà occupés).';
        if ($stats['created'] > 0 && $stats['skipped'] > 0) {
            $msg .= " ({$stats['skipped']} créneau(x) en conflit ignoré(s)).";
        }

        return response()->json([
            'success' => true,
            'message' => $msg,
            'data' => [
                'created_count' => $stats['created'],
                'skipped_count' => $stats['skipped'],
            ],
        ], 200);
    }

    // =========================================================================
    // 4. GESTION DES RÉCLAMATIONS LITIGIEUSES & DÉCISIONS FINALES
    // =========================================================================

    /**
     * Liste globale des réclamations de l'établissement.
     */
    public function complaints(Request $request): JsonResponse
    {
        $query = Complaint::with([
            'attendanceRecord.session.assignment.subject',
            'attendanceRecord.session.assignment.schoolClass',
            'attendanceRecord.session.assignment.teacher.user',
            'student.user',
            'attachments',
        ]);

        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }
        if ($request->filled('student_id')) {
            $query->where('student_id', $request->student_id);
        }
        if ($request->filled('class_id')) {
            $query->whereHas('attendanceRecord.session.assignment', function ($q) use ($request) {
                $q->where('class_id', $request->class_id);
            });
        }
        if ($request->filled('teacher_id')) {
            $query->whereHas('attendanceRecord.session.assignment', function ($q) use ($request) {
                $q->where('teacher_id', $request->teacher_id);
            });
        }

        $complaints = $query->orderByDesc('id')->get();

        return response()->json([
            'success' => true,
            'message' => 'Toutes les réclamations de l\'établissement récupérées avec succès.',
            'count' => $complaints->count(),
            'data' => ComplaintResource::collection($complaints),
        ], 200);
    }

    /**
     * Détail d'une réclamation avec pièces jointes et commentaires.
     */
    public function showComplaint(Request $request, int $id): JsonResponse
    {
        $complaint = Complaint::with([
            'attendanceRecord.session.assignment.subject',
            'attendanceRecord.session.assignment.schoolClass',
            'attendanceRecord.session.assignment.teacher.user',
            'student.user',
            'attachments',
        ])->find($id);

        if (! $complaint) {
            return response()->json([
                'success' => false,
                'message' => 'Réclamation introuvable.',
            ], 404);
        }

        return response()->json([
            'success' => true,
            'message' => 'Détails de la réclamation récupérés avec succès.',
            'data' => new ComplaintResource($complaint),
        ], 200);
    }

    /**
     * Décision finale du directeur sur une réclamation litigieuse.
     */
    public function decideComplaint(DirectorComplaintDecisionRequest $request, int $id): JsonResponse
    {
        $complaint = Complaint::with('attendanceRecord')->find($id);

        if (! $complaint) {
            return response()->json([
                'success' => false,
                'message' => 'Réclamation introuvable.',
            ], 404);
        }

        $oldValues = [
            'status' => $complaint->status,
            'director_decision' => $complaint->director_decision,
            'resolved_at' => $complaint->resolved_at?->toISOString(),
        ];

        $newStatus = $request->status;
        $complaint->status = $newStatus;
        $complaint->director_decision = $request->director_decision;
        $complaint->resolved_at = now();
        $complaint->save();

        // Répercussion sur l'émargement de présence
        if ($newStatus === 'ACCEPTEE') {
            $complaint->attendanceRecord->update(['justification_status' => 'JUSTIFIEE']);
        } elseif ($newStatus === 'REFUSEE') {
            $complaint->attendanceRecord->update(['justification_status' => 'NON_JUSTIFIEE']);
        }

        // Trace d'audit inaltérable
        AuditLog::create([
            'user_id' => $request->user()->id,
            'action' => 'DIRECTOR_DECISION_COMPLAINT',
            'entity_type' => 'Complaint',
            'entity_id' => $complaint->id,
            'old_values' => $oldValues,
            'new_values' => [
                'status' => $complaint->status,
                'director_decision' => $complaint->director_decision,
                'resolved_at' => $complaint->resolved_at->toISOString(),
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Décision directoriale définitive enregistrée avec succès.',
            'data' => new ComplaintResource($complaint->load([
                'attendanceRecord.session.assignment.subject',
                'student.user',
                'attachments',
            ])),
        ], 200);
    }

    /**
     * Télécharger n'importe quelle pièce justificative en tant que directeur.
     */
    public function downloadAttachment(Request $request, int $complaintId, int $attachmentId): Response
    {
        $complaint = Complaint::find($complaintId);

        if (! $complaint) {
            return response()->json([
                'success' => false,
                'message' => 'Réclamation introuvable.',
            ], 404);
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

    // =========================================================================
    // 5. HISTORIQUE, AUDIT ET TRAÇABILITÉ (LECTURE SEULE INALTÉRABLE)
    // =========================================================================

    /**
     * Consulter l'historique d'audit des opérations du système.
     */
    public function auditLogs(Request $request): JsonResponse
    {
        $query = AuditLog::with('user');

        // Filtre par action
        if ($request->filled('action')) {
            $query->where('action', $request->action);
        }

        // Filtre par type d'entité
        if ($request->filled('entity_type')) {
            $query->where('entity_type', $request->entity_type);
        }

        // Filtre par identifiant d'entité
        if ($request->filled('entity_id')) {
            $query->where('entity_id', $request->entity_id);
        }

        // Filtre par utilisateur auteur
        if ($request->filled('user_id')) {
            $query->where('user_id', $request->user_id);
        }

        // Filtre par intervalle de dates
        if ($request->filled('start_date')) {
            $query->whereDate('created_at', '>=', $request->start_date);
        }
        if ($request->filled('end_date')) {
            $query->whereDate('created_at', '<=', $request->end_date);
        }

        $logs = $query->orderBy('id', 'desc')->take(200)->get();

        return response()->json([
            'success' => true,
            'message' => 'Journal d\'audit récupéré avec succès.',
            'count' => $logs->count(),
            'data' => AuditLogResource::collection($logs),
        ], 200);
    }
}
