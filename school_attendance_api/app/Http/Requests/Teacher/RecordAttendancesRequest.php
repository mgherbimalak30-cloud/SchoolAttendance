<?php

namespace App\Http\Requests\Teacher;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

class RecordAttendancesRequest extends FormRequest
{
    /**
     * Détermine si l'utilisateur est autorisé à effectuer cette requête.
     */
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'enseignant';
    }

    /**
     * Règles de validation pour l'enregistrement de l'émargement d'une séance.
     *
     * @return array<string, \Illuminate\Contracts\Validation\ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        return [
            'attendances' => ['required', 'array', 'min:1'],
            'attendances.*.student_id' => ['required', 'integer', 'exists:students,id'],
            'attendances.*.status' => ['required', 'string', Rule::in(['PRESENT', 'ABSENT', 'RETARD'])],
            'attendances.*.student_reason' => ['nullable', 'string', 'max:500'],
        ];
    }

    /**
     * Messages d'erreur en français.
     *
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'attendances.required' => 'La liste des émargements est obligatoire.',
            'attendances.array' => 'La liste des émargements doit être un tableau.',
            'attendances.min' => 'Au moins un émargement d\'étudiant doit être fourni.',
            'attendances.*.student_id.required' => 'L\'identifiant de l\'étudiant est obligatoire.',
            'attendances.*.student_id.exists' => 'L\'étudiant sélectionné n\'existe pas.',
            'attendances.*.status.required' => 'Le statut de présence est obligatoire.',
            'attendances.*.status.in' => 'Le statut doit être PRESENT, ABSENT ou RETARD.',
        ];
    }

    /**
     * Formatage cohérent des erreurs de validation en JSON.
     */
    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Erreur de validation des émargements fournis.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
