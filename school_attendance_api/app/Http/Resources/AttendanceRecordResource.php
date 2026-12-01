<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AttendanceRecordResource extends JsonResource
{
    /**
     * Transforme l'enregistrement de présence/absence en tableau JSON.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'status' => $this->status,
            'declared_by_student' => (bool) $this->declared_by_student,
            'justification_status' => $this->justification_status,
            'teacher_confirmed' => (bool) $this->teacher_confirmed,
            'student_reason' => $this->student_reason,
            'session' => [
                'id' => $this->session?->id,
                'date' => $this->session?->session_date ? $this->session->session_date->format('Y-m-d') : null,
                'start_time' => substr($this->session?->start_time ?? '', 0, 5),
                'end_time' => substr($this->session?->end_time ?? '', 0, 5),
                'room' => $this->session?->room,
                'subject' => [
                    'id' => $this->session?->assignment?->subject?->id,
                    'code' => $this->session?->assignment?->subject?->code,
                    'name' => $this->session?->assignment?->subject?->name,
                    'coefficient' => $this->session?->assignment?->subject?->coefficient,
                ],
                'teacher' => [
                    'id' => $this->session?->assignment?->teacher?->id,
                    'name' => $this->session?->assignment?->teacher?->user?->name,
                ],
            ],
            'complaint' => $this->when($this->relationLoaded('complaint') && $this->complaint, function () {
                return [
                    'id' => $this->complaint->id,
                    'subject' => $this->complaint->subject,
                    'status' => $this->complaint->status,
                    'teacher_comment' => $this->complaint->teacher_comment,
                    'director_decision' => $this->complaint->director_decision,
                    'has_attachments' => $this->complaint->attachments()->exists(),
                ];
            }),
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
