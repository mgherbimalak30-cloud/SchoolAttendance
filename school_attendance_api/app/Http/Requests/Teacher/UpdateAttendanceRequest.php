<?php

namespace App\Http\Requests\Teacher;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

class UpdateAttendanceRequest extends FormRequest
{
    /**
     * Détermine si l'utilisateur est autorisé à effectuer cette requête.
     */
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'enseignant';
    }

    /**
     * Règles de validation pour la mise à jour d'un émargement individuel.
     *
     * @return array<string, \Illuminate\Contracts\Validation\ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        return [
            'status' => ['required', 'string', Rule::in(['PRESENT', 'ABSENT', 'RETARD'])],
            'teacher_confirmed' => ['nullable', 'boolean'],
            'student_reason' => ['nullable', 'string', 'max:500'],
        ];
    }

    /**
     * Messages d'erreur personnalisés.
     *
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'status.required' => 'Le statut de présence est obligatoire.',
            'status.in' => 'Le statut doit être PRESENT, ABSENT ou RETARD.',
            'teacher_confirmed.boolean' => 'La confirmation doit être un booléen.',
        ];
    }

    /**
     * Formatage cohérent des erreurs de validation en JSON.
     */
    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Erreur de validation de l\'émargement.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
