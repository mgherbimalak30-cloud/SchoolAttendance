<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class SessionResource extends JsonResource
{
    /**
     * Transforme la séance en tableau JSON pour l'emploi du temps.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'date' => $this->session_date ? $this->session_date->format('Y-m-d') : null,
            'start_time' => substr($this->start_time, 0, 5),
            'end_time' => substr($this->end_time, 0, 5),
            'room' => $this->room,
            'status' => $this->status,
            'subject' => [
                'id' => $this->assignment?->subject?->id,
                'code' => $this->assignment?->subject?->code,
                'name' => $this->assignment?->subject?->name,
                'coefficient' => $this->assignment?->subject?->coefficient,
            ],
            'teacher' => [
                'id' => $this->assignment?->teacher?->id,
                'name' => $this->assignment?->teacher?->user?->name,
                'specialty' => $this->assignment?->teacher?->specialty,
            ],
            'class' => [
                'id' => $this->assignment?->schoolClass?->id,
                'name' => $this->assignment?->schoolClass?->name,
                'level' => $this->assignment?->schoolClass?->level,
                'academic_year' => $this->assignment?->schoolClass?->academic_year,
            ],
        ];
    }
}
