<?php

namespace App\Http\Requests\Director;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

class DirectorComplaintDecisionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'directeur';
    }

    public function rules(): array
    {
        return [
            'status' => ['required', 'string', Rule::in(['ACCEPTEE', 'REFUSEE'])],
            'director_decision' => ['required', 'string', 'min:5', 'max:2000'],
        ];
    }

    public function messages(): array
    {
        return [
            'status.required' => 'La décision finale (ACCEPTEE ou REFUSEE) est obligatoire.',
            'status.in' => 'La décision finale doit être ACCEPTEE ou REFUSEE.',
            'director_decision.required' => 'Le motif officiel de la décision de direction est obligatoire.',
            'director_decision.min' => 'Le motif de la décision doit comporter au moins :min caractères.',
        ];
    }

    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Erreur de validation lors de la prise de décision sur la réclamation.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
