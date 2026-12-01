<?php

namespace App\Http\Requests\Student;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;

class DeclareAbsenceRequest extends FormRequest
{
    /**
     * Détermine si l'utilisateur est autorisé à effectuer cette requête.
     */
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'etudiant';
    }

    /**
     * Règles de validation pour la déclaration d'absence.
     *
     * @return array<string, \Illuminate\Contracts\Validation\ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        return [
            'session_id' => ['required', 'integer', 'exists:sessions,id'],
            'reason' => ['required', 'string', 'min:5', 'max:1000'],
        ];
    }

    /**
     * Messages d'erreur personnalisés en français.
     *
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'session_id.required' => 'La séance est obligatoire.',
            'session_id.integer' => 'L\'identifiant de la séance doit être un entier valide.',
            'session_id.exists' => 'La séance sélectionnée n\'existe pas.',
            'reason.required' => 'Le motif de l\'absence est obligatoire.',
            'reason.string' => 'Le motif de l\'absence doit être une chaîne de caractères.',
            'reason.min' => 'Le motif doit comporter au moins :min caractères.',
            'reason.max' => 'Le motif ne peut pas dépasser :max caractères.',
        ];
    }

    /**
     * Gestion des erreurs de validation au format JSON cohérent.
     */
    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Erreur de validation des données fournies.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
