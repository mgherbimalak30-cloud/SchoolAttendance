<?php

namespace App\Http\Requests\Teacher;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

class ReviewAbsenceDeclarationRequest extends FormRequest
{
    /**
     * Détermine si l'utilisateur est autorisé à effectuer cette requête.
     */
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'enseignant';
    }

    /**
     * Règles de validation pour la confirmation ou correction d'une déclaration d'absence.
     *
     * @return array<string, \Illuminate\Contracts\Validation\ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        return [
            'status' => ['nullable', 'string', Rule::in(['ABSENT', 'PRESENT', 'RETARD'])],
            'teacher_confirmed' => ['nullable', 'boolean'],
            'teacher_comment' => ['nullable', 'string', 'max:500'],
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
            'status.in' => 'Le statut doit être ABSENT, PRESENT ou RETARD.',
            'teacher_confirmed.boolean' => 'La confirmation doit être un booléen.',
        ];
    }

    /**
     * Formatage JSON cohérent des erreurs de validation.
     */
    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Erreur de validation lors de la revue de la déclaration d\'absence.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
