<?php

use App\Http\Controllers\Api\AuthController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| API Routes - SchoolAttendance
|--------------------------------------------------------------------------
*/

// ==========================================
// 1. Routes publiques (Authentification)
// ==========================================
Route::prefix('auth')->group(function () {
    Route::post('/login', [AuthController::class, 'login']);
});

// ==========================================
// 2. Routes protégées par Sanctum (Connecté)
// ==========================================
Route::middleware('auth:sanctum')->group(function () {
    // Gestion du compte et session
    Route::prefix('auth')->group(function () {
        Route::post('/logout', [AuthController::class, 'logout']);
        Route::get('/me', [AuthController::class, 'me']);
    });

    // Téléchargement sécurisé unifié de pièces jointes (accessible aux 3 rôles avec vérification RBAC stricte)
    Route::get('/complaints/{complaintId}/attachments/{attachmentId}/download', [\App\Http\Controllers\Api\AttachmentDownloadController::class, 'download']);

    // ==========================================
    // Espace Étudiant (Rôle: etudiant)
    // ==========================================
    Route::middleware('role:etudiant')->prefix('student')->group(function () {
        // Tableau de bord
        Route::get('/dashboard', [\App\Http\Controllers\Api\StudentController::class, 'dashboard']);

        // Emploi du temps
        Route::get('/timetable', [\App\Http\Controllers\Api\StudentController::class, 'timetable']);

        // Présences & Bilan d'assiduité
        Route::get('/attendances', [\App\Http\Controllers\Api\StudentController::class, 'attendances']);

        // Déclaration d'absence
        Route::post('/absences/declare', [\App\Http\Controllers\Api\StudentController::class, 'declareAbsence']);

        // Réclamations & Justificatifs
        Route::post('/complaints', [\App\Http\Controllers\Api\StudentController::class, 'submitComplaint']);
        Route::post('/absences/{id}/justify', [\App\Http\Controllers\Api\StudentController::class, 'submitComplaint']);
        Route::get('/complaints', [\App\Http\Controllers\Api\StudentController::class, 'complaints']);
        Route::get('/complaints/{id}', [\App\Http\Controllers\Api\StudentController::class, 'showComplaint']);
        Route::get('/complaints/{complaintId}/attachments/{attachmentId}/download', [\App\Http\Controllers\Api\StudentController::class, 'downloadAttachment']);
    });

    // ==========================================
    // Espace Enseignant (Rôle: enseignant)
    // ==========================================
    Route::middleware('role:enseignant')->prefix('teacher')->group(function () {
        // Tableau de bord
        Route::get('/dashboard', [\App\Http\Controllers\Api\TeacherController::class, 'dashboard']);

        // Cours & Séances
        Route::get('/courses', [\App\Http\Controllers\Api\TeacherController::class, 'courses']);
        Route::get('/sessions', [\App\Http\Controllers\Api\TeacherController::class, 'sessions']);
        Route::get('/sessions/{id}', [\App\Http\Controllers\Api\TeacherController::class, 'showSession']);
        Route::get('/classes/{id}/students', [\App\Http\Controllers\Api\TeacherController::class, 'classStudents']);
        Route::get('/timetable', [\App\Http\Controllers\Api\TeacherController::class, 'timetable']);

        // Gestion des présences / Émargement
        Route::get('/sessions/{id}/roster', [\App\Http\Controllers\Api\TeacherController::class, 'sessionRoster']);
        Route::post('/sessions/{id}/attendances', [\App\Http\Controllers\Api\TeacherController::class, 'recordAttendances']);
        Route::put('/attendances/{id}', [\App\Http\Controllers\Api\TeacherController::class, 'updateAttendance']);

        // Déclarations d'absence
        Route::get('/absence-declarations', [\App\Http\Controllers\Api\TeacherController::class, 'absenceDeclarations']);
        Route::put('/absence-declarations/{id}/confirm', [\App\Http\Controllers\Api\TeacherController::class, 'reviewAbsenceDeclaration']);

        // Réclamations & Justificatifs
        Route::get('/complaints', [\App\Http\Controllers\Api\TeacherController::class, 'complaints']);
        Route::get('/complaints/{id}', [\App\Http\Controllers\Api\TeacherController::class, 'showComplaint']);
        Route::put('/complaints/{id}/comment', [\App\Http\Controllers\Api\TeacherController::class, 'reviewComplaint']);
        Route::get('/complaints/{complaintId}/attachments/{attachmentId}/download', [\App\Http\Controllers\Api\TeacherController::class, 'downloadAttachment']);

        // Rapports d'assiduité
        Route::get('/reports/attendance', [\App\Http\Controllers\Api\AttendanceReportController::class, 'preview']);
        Route::get('/reports/attendance/export', [\App\Http\Controllers\Api\AttendanceReportController::class, 'export']);
    });

    // ==========================================
    // Espace Directeur (Rôle: directeur)
    // ==========================================
    Route::middleware('role:directeur')->prefix('director')->group(function () {
        // 1. Tableau de bord & KPIs
        Route::get('/dashboard', [\App\Http\Controllers\Api\DirectorController::class, 'dashboard']);

        // 2. Gestion des utilisateurs
        Route::get('/students', [\App\Http\Controllers\Api\DirectorController::class, 'students']);
        Route::get('/students/unassigned', [\App\Http\Controllers\Api\DirectorController::class, 'unassignedStudents']);
        Route::post('/students', [\App\Http\Controllers\Api\DirectorController::class, 'storeStudent']);
        Route::get('/students/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'showStudent']);
        Route::put('/students/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'updateStudent']);
        Route::put('/students/{id}/class', [\App\Http\Controllers\Api\DirectorController::class, 'transferStudentClass']);
        Route::patch('/students/{id}/toggle-status', [\App\Http\Controllers\Api\DirectorController::class, 'toggleStudentStatus']);

        Route::get('/teachers', [\App\Http\Controllers\Api\DirectorController::class, 'teachers']);
        Route::post('/teachers', [\App\Http\Controllers\Api\DirectorController::class, 'storeTeacher']);
        Route::get('/teachers/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'showTeacher']);
        Route::put('/teachers/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'updateTeacher']);
        Route::patch('/teachers/{id}/toggle-status', [\App\Http\Controllers\Api\DirectorController::class, 'toggleTeacherStatus']);

        // 3. Gestion pédagogique
        // Matières
        Route::get('/subjects', [\App\Http\Controllers\Api\DirectorController::class, 'subjects']);
        Route::post('/subjects', [\App\Http\Controllers\Api\DirectorController::class, 'storeSubject']);
        Route::put('/subjects/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'updateSubject']);
        Route::delete('/subjects/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'deleteSubject']);

        // Classes
        Route::get('/classes', [\App\Http\Controllers\Api\DirectorController::class, 'classes']);
        Route::post('/classes', [\App\Http\Controllers\Api\DirectorController::class, 'storeClass']);
        Route::get('/classes/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'showClass']);
        Route::put('/classes/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'updateClass']);
        Route::delete('/classes/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'deleteClass']);
        Route::get('/classes/{id}/students', [\App\Http\Controllers\Api\DirectorController::class, 'classStudents']);
        Route::post('/classes/{id}/students', [\App\Http\Controllers\Api\DirectorController::class, 'enrollMultipleStudents']);
        Route::post('/classes/{id}/enroll-students', [\App\Http\Controllers\Api\DirectorController::class, 'enrollMultipleStudents']);
        Route::delete('/classes/{id}/students/{studentId}', [\App\Http\Controllers\Api\DirectorController::class, 'removeStudentFromClass']);

        // Inscriptions
        Route::post('/enrollments', [\App\Http\Controllers\Api\DirectorController::class, 'enrollStudent']);
        Route::delete('/enrollments/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'removeEnrollment']);

        // Affectations
        Route::get('/assignments', [\App\Http\Controllers\Api\DirectorController::class, 'assignments']);
        Route::post('/assignments', [\App\Http\Controllers\Api\DirectorController::class, 'storeAssignment']);
        Route::delete('/assignments/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'deleteAssignment']);

        // Séances & Emploi du temps
        Route::get('/sessions', [\App\Http\Controllers\Api\DirectorController::class, 'sessions']);
        Route::post('/sessions', [\App\Http\Controllers\Api\DirectorController::class, 'storeSession']);
        Route::get('/sessions/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'showSession']);
        Route::put('/sessions/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'updateSession']);
        Route::delete('/sessions/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'deleteSession']);
        Route::patch('/sessions/{id}/cancel', [\App\Http\Controllers\Api\DirectorController::class, 'cancelSession']);
        Route::get('/timetable', [\App\Http\Controllers\Api\DirectorController::class, 'timetable']);
        Route::post('/timetable/duplicate-week', [\App\Http\Controllers\Api\DirectorController::class, 'duplicateWeek']);

        // 4. Réclamations litigieuses & Décisions
        Route::get('/complaints', [\App\Http\Controllers\Api\DirectorController::class, 'complaints']);
        Route::get('/complaints/{id}', [\App\Http\Controllers\Api\DirectorController::class, 'showComplaint']);
        Route::put('/complaints/{id}/decision', [\App\Http\Controllers\Api\DirectorController::class, 'decideComplaint']);
        Route::get('/complaints/{complaintId}/attachments/{attachmentId}/download', [\App\Http\Controllers\Api\DirectorController::class, 'downloadAttachment']);

        // 5. Audit & Historique
        Route::get('/audit-logs', [\App\Http\Controllers\Api\DirectorController::class, 'auditLogs']);

        // 6. Rapports d'assiduité & Exports
        Route::get('/reports/attendance', [\App\Http\Controllers\Api\AttendanceReportController::class, 'preview']);
        Route::get('/reports/attendance/export', [\App\Http\Controllers\Api\AttendanceReportController::class, 'export']);
    });

    // Endpoints de vérification des rôles (Middleware CheckRole)
    Route::prefix('test')->group(function () {
        Route::get('/student', function () {
            return response()->json([
                'success' => true,
                'message' => 'Accès autorisé : vous êtes bien dans l\'espace réservé aux Étudiants.',
                'user' => request()->user()->name,
                'role' => request()->user()->role,
            ]);
        })->middleware('role:etudiant');

        Route::get('/teacher', function () {
            return response()->json([
                'success' => true,
                'message' => 'Accès autorisé : vous êtes bien dans l\'espace réservé aux Enseignants.',
                'user' => request()->user()->name,
                'role' => request()->user()->role,
            ]);
        })->middleware('role:enseignant');

        Route::get('/director', function () {
            return response()->json([
                'success' => true,
                'message' => 'Accès autorisé : vous êtes bien dans l\'espace réservé au Directeur.',
                'user' => request()->user()->name,
                'role' => request()->user()->role,
            ]);
        })->middleware('role:directeur');
    });
});
