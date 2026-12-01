<?php

namespace App\Http\Requests\Teacher;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

class ReviewComplaintRequest extends FormRequest
{
    /**
     * Détermine si l'utilisateur est autorisé à effectuer cette requête.
     */
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'enseignant';
    }

    /**
     * Règles de validation pour l'examen d'une réclamation par l'enseignant.
     *
     * @return array<string, \Illuminate\Contracts\Validation\ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        return [
            'teacher_comment' => ['required', 'string', 'min:3', 'max:2000'],
            'status' => ['nullable', 'string', Rule::in(['EN_ATTENTE', 'ACCEPTEE', 'REFUSEE'])],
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
            'teacher_comment.required' => 'Le commentaire de l\'enseignant est obligatoire.',
            'teacher_comment.min' => 'Le commentaire doit comporter au moins :min caractères.',
            'status.in' => 'Le statut doit être EN_ATTENTE, ACCEPTEE ou REFUSEE.',
        ];
    }

    /**
     * Formatage JSON cohérent des erreurs de validation.
     */
    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Erreur de validation du formulaire de réclamation.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
