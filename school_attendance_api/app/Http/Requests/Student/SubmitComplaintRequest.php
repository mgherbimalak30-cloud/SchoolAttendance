<?php

namespace App\Http\Requests\Student;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;

class SubmitComplaintRequest extends FormRequest
{
    /**
     * Détermine si l'utilisateur est autorisé à effectuer cette requête.
     */
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'etudiant';
    }

    /**
     * Préparer les données pour validation (permet d'injecter l'id de la route si appelée via /absences/{id}/justify).
     */
    protected function prepareForValidation(): void
    {
        if ($this->route('id') && ! $this->has('attendance_record_id')) {
            $this->merge([
                'attendance_record_id' => $this->route('id'),
            ]);
        }
    }

    /**
     * Règles de validation pour la réclamation / justificatif.
     *
     * @return array<string, \Illuminate\Contracts\Validation\ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        return [
            'attendance_record_id' => ['required', 'integer', 'exists:attendance_records,id'],
            'subject' => ['required', 'string', 'min:3', 'max:200'],
            'description' => ['required', 'string', 'min:5', 'max:2000'],
            'attachment' => ['nullable', 'file', 'mimes:pdf,jpg,jpeg,png', 'max:5120'], // Max 5MB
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
            'attendance_record_id.required' => 'L\'émargement concerné est obligatoire.',
            'attendance_record_id.integer' => 'L\'identifiant de l\'émargement doit être un entier valide.',
            'attendance_record_id.exists' => 'L\'émargement sélectionné n\'existe pas.',
            'subject.required' => 'L\'objet de la réclamation est obligatoire.',
            'subject.min' => 'L\'objet doit comporter au moins :min caractères.',
            'subject.max' => 'L\'objet ne peut pas dépasser :max caractères.',
            'description.required' => 'La description de la réclamation est obligatoire.',
            'description.min' => 'La description doit comporter au moins :min caractères.',
            'description.max' => 'La description ne peut pas dépasser :max caractères.',
            'attachment.file' => 'Le justificatif doit être un fichier valide.',
            'attachment.mimes' => 'Le fichier justificatif doit être au format PDF, JPG, JPEG ou PNG.',
            'attachment.max' => 'La taille du fichier justificatif ne doit pas dépasser 5 Mo.',
        ];
    }

    /**
     * Formatage cohérent des erreurs de validation en JSON.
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
