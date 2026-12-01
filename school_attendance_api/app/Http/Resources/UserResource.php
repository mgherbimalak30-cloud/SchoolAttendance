<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'role' => $this->role,
            'phone' => $this->phone,
            'is_active' => (bool) $this->is_active,
            'profile' => $this->when($this->relationLoaded('student') || $this->relationLoaded('teacher'), function () {
                if ($this->isStudent() && $this->student) {
                    return [
                        'type' => 'student',
                        'student_id' => $this->student->id,
                        'student_number' => $this->student->student_number,
                        'birth_date' => $this->student->birth_date?->format('Y-m-d'),
                    ];
                }

                if ($this->isTeacher() && $this->teacher) {
                    return [
                        'type' => 'teacher',
                        'teacher_id' => $this->teacher->id,
                        'teacher_number' => $this->teacher->teacher_number,
                        'specialty' => $this->teacher->specialty,
                    ];
                }

                return null;
            }),
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
