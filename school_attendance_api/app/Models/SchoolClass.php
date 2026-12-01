<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class SchoolClass extends Model
{
    use HasFactory;

    protected $table = 'classes';

    protected $fillable = [
        'name',
        'level',
        'academic_year',
    ];

    /**
     * Inscriptions des étudiants dans cette classe
     */
    public function enrollments(): HasMany
    {
        return $this->hasMany(Enrollment::class, 'class_id');
    }

    /**
     * Étudiants associés à cette classe via la table pivot enrollments
     */
    public function students(): BelongsToMany
    {
        return $this->belongsToMany(Student::class, 'enrollments', 'class_id', 'student_id')
            ->withPivot(['id', 'academic_year', 'status'])
            ->withTimestamps();
    }

    /**
     * Étudiants activement inscrits dans cette classe
     */
    public function activeStudents(): BelongsToMany
    {
        return $this->students()->wherePivot('status', 'ACTIF');
    }

    /**
     * Affectations de cours pour cette classe
     */
    public function assignments(): HasMany
    {
        return $this->hasMany(TeachingAssignment::class, 'class_id');
    }
}
