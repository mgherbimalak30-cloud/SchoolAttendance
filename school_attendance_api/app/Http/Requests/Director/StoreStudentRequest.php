<?php

namespace App\Http\Requests\Director;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;

class StoreStudentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'directeur';
    }

    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:150'],
            'email' => ['required', 'string', 'email', 'max:150', 'unique:users,email'],
            'password' => ['nullable', 'string', 'min:6'],
            'phone' => ['nullable', 'string', 'max:30'],
            'student_number' => ['required', 'string', 'max:50', 'unique:students,student_number'],
            'birth_date' => ['nullable', 'date'],
            'class_id' => ['nullable', 'integer', 'exists:classes,id'],
            'academic_year' => ['nullable', 'string', 'max:20'],
        ];
    }

    public function messages(): array
    {
        return [
            'name.required' => 'Le nom complet de l\'étudiant est obligatoire.',
            'email.required' => 'L\'adresse email est obligatoire.',
            'email.email' => 'L\'adresse email doit être valide.',
            'email.unique' => 'Cette adresse email est déjà utilisée par un autre compte.',
            'student_number.required' => 'Le matricule étudiant est obligatoire.',
            'student_number.unique' => 'Ce matricule étudiant est déjà attribué.',
            'class_id.exists' => 'La classe sélectionnée n\'existe pas.',
        ];
    }

    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Erreur de validation lors de la création de l\'étudiant.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
