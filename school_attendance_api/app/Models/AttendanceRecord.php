<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

class AttendanceRecord extends Model
{
    use HasFactory;

    protected $fillable = [
        'session_id',
        'student_id',
        'status',
        'declared_by_student',
        'justification_status',
        'teacher_confirmed',
        'student_reason',
    ];

    protected function casts(): array
    {
        return [
            'declared_by_student' => 'boolean',
            'teacher_confirmed' => 'boolean',
        ];
    }

    /**
     * Séance concernée
     */
    public function session(): BelongsTo
    {
        return $this->belongsTo(Session::class);
    }

    /**
     * Étudiant concerné
     */
    public function student(): BelongsTo
    {
        return $this->belongsTo(Student::class);
    }

    /**
     * Réclamation éventuelle liée à cette présence
     */
    public function complaint(): HasOne
    {
        return $this->hasOne(Complaint::class);
    }
}
