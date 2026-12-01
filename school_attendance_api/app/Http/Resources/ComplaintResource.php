<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ComplaintResource extends JsonResource
{
    /**
     * Transforme la réclamation en tableau JSON.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'attendance_record_id' => $this->attendance_record_id,
            'subject' => $this->subject,
            'description' => $this->description,
            'status' => $this->status,
            'teacher_comment' => $this->teacher_comment,
            'director_decision' => $this->director_decision,
            'resolved_at' => $this->resolved_at?->toISOString(),
            'created_at' => $this->created_at?->toISOString(),
            'attendance_record' => $this->when($this->relationLoaded('attendanceRecord') && $this->attendanceRecord, function () {
                return [
                    'id' => $this->attendanceRecord->id,
                    'status' => $this->attendanceRecord->status,
                    'justification_status' => $this->attendanceRecord->justification_status,
                    'session' => [
                        'id' => $this->attendanceRecord->session?->id,
                        'date' => $this->attendanceRecord->session?->session_date ? $this->attendanceRecord->session->session_date->format('Y-m-d') : null,
                        'start_time' => substr($this->attendanceRecord->session?->start_time ?? '', 0, 5),
                        'end_time' => substr($this->attendanceRecord->session?->end_time ?? '', 0, 5),
                        'room' => $this->attendanceRecord->session?->room,
                        'subject' => [
                            'id' => $this->attendanceRecord->session?->assignment?->subject?->id,
                            'code' => $this->attendanceRecord->session?->assignment?->subject?->code,
                            'name' => $this->attendanceRecord->session?->assignment?->subject?->name,
                        ],
                    ],
                ];
            }),
            'attachments' => $this->when($this->relationLoaded('attachments'), function () use ($request) {
                $user = $request?->user();
                $prefix = 'student';

                if ($user) {
                    if ($user->isTeacher() || ($request && $request->is('api/teacher/*'))) {
                        $prefix = 'teacher';
                    } elseif ($user->isDirector() || ($request && $request->is('api/director/*'))) {
                        $prefix = 'director';
                    }
                } elseif ($request) {
                    if ($request->is('api/teacher/*')) {
                        $prefix = 'teacher';
                    } elseif ($request->is('api/director/*')) {
                        $prefix = 'director';
                    }
                }

                return $this->attachments->map(function ($attachment) use ($prefix) {
                    return [
                        'id' => $attachment->id,
                        'original_filename' => $attachment->original_filename,
                        'mime_type' => $attachment->mime_type,
                        'file_size' => $attachment->file_size,
                        'download_url' => url('/api/' . $prefix . '/complaints/' . $this->id . '/attachments/' . $attachment->id . '/download'),
                    ];
                });
            }),
        ];
    }
}
