<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class SchoolClassResource extends JsonResource
{
    /**
     * Transforme la classe en tableau JSON.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'level' => $this->level,
            'academic_year' => $this->academic_year,
            'active_students_count' => $this->enrollments()->where('status', 'ACTIF')->count(),
            'assignments_count' => $this->assignments()->count(),
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
