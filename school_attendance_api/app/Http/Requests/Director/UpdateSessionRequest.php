<?php

namespace App\Http\Requests\Director;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

class UpdateSessionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'directeur';
    }

    public function rules(): array
    {
        return [
            'teaching_assignment_id' => ['nullable', 'integer', 'exists:teaching_assignments,id'],
            'class_id' => ['nullable', 'integer', 'exists:classes,id'],
            'subject_id' => ['nullable', 'integer', 'exists:subjects,id'],
            'teacher_id' => ['nullable', 'integer', 'exists:teachers,id'],
            'session_date' => ['sometimes', 'required', 'date'],
            'start_time' => ['sometimes', 'required', 'date_format:H:i'],
            'end_time' => ['sometimes', 'required', 'date_format:H:i'],
            'room' => ['sometimes', 'required', 'string', 'max:50'],
            'status' => ['sometimes', 'required', 'string', Rule::in(['PLANIFIEE', 'EFFECTUEE', 'ANNULEE'])],
        ];
    }

    public function messages(): array
    {
        return [
            'class_id.exists' => 'La classe sélectionnée n\'existe pas.',
            'subject_id.exists' => 'La matière sélectionnée n\'existe pas.',
            'teacher_id.exists' => 'L\'enseignant sélectionné n\'existe pas.',
            'session_date.required' => 'La date de la séance est obligatoire.',
            'start_time.required' => 'L\'heure de début est obligatoire.',
            'end_time.required' => 'L\'heure de fin est obligatoire.',
            'room.required' => 'La salle de cours est obligatoire.',
        ];
    }

    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Erreur de validation lors de la mise à jour de la séance.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
