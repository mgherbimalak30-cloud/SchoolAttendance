<?php

namespace App\Http\Requests\Director;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

class StoreSessionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'directeur';
    }

    public function rules(): array
    {
        return [
            'teaching_assignment_id' => ['nullable', 'integer', 'exists:teaching_assignments,id'],
            'class_id' => ['required_without:teaching_assignment_id', 'nullable', 'integer', 'exists:classes,id'],
            'subject_id' => ['required_without:teaching_assignment_id', 'nullable', 'integer', 'exists:subjects,id'],
            'teacher_id' => ['required_without:teaching_assignment_id', 'nullable', 'integer', 'exists:teachers,id'],
            'session_date' => ['required', 'date'],
            'start_time' => ['required', 'date_format:H:i', 'before:end_time'],
            'end_time' => ['required', 'date_format:H:i', 'after:start_time'],
            'room' => ['required', 'string', 'max:50'],
            'status' => ['nullable', 'string', Rule::in(['PLANIFIEE', 'EFFECTUEE', 'ANNULEE'])],
            'repeat_weeks' => ['nullable', 'integer', 'min:1', 'max:30'],
        ];
    }

    public function messages(): array
    {
        return [
            'teaching_assignment_id.required_without' => 'L\'affectation pédagogique (ou la classe, la matière et l\'enseignant) est obligatoire.',
            'class_id.required_without' => 'La classe est obligatoire.',
            'class_id.exists' => 'La classe sélectionnée n\'existe pas.',
            'subject_id.required_without' => 'La matière est obligatoire.',
            'subject_id.exists' => 'La matière sélectionnée n\'existe pas.',
            'teacher_id.required_without' => 'L\'enseignant est obligatoire.',
            'teacher_id.exists' => 'L\'enseignant sélectionné n\'existe pas.',
            'session_date.required' => 'La date de la séance est obligatoire.',
            'start_time.required' => 'L\'heure de début est obligatoire.',
            'end_time.required' => 'L\'heure de fin est obligatoire.',
            'end_time.after' => 'L\'heure de fin doit être postérieure à l\'heure de début.',
            'room.required' => 'La salle de cours est obligatoire.',
        ];
    }

    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Erreur de validation lors de la création de la séance.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
