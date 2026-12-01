<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class TeachingAssignmentResource extends JsonResource
{
    /**
     * Transforme l'affectation pédagogique en tableau JSON.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'academic_year' => $this->academic_year,
            'subject' => [
                'id' => $this->subject?->id,
                'code' => $this->subject?->code,
                'name' => $this->subject?->name,
                'description' => $this->subject?->description,
                'coefficient' => $this->subject?->coefficient,
            ],
            'class' => [
                'id' => $this->schoolClass?->id,
                'name' => $this->schoolClass?->name,
                'level' => $this->schoolClass?->level,
                'academic_year' => $this->schoolClass?->academic_year,
                'students_count' => $this->schoolClass?->enrollments()->where('status', 'ACTIF')->count() ?? 0,
            ],
            'teacher' => [
                'id' => $this->teacher?->id,
                'name' => $this->teacher?->user?->name,
                'specialty' => $this->teacher?->specialty,
            ],
            'sessions_count' => $this->sessions()->count(),
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
