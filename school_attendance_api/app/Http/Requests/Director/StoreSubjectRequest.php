<?php

namespace App\Http\Requests\Director;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;

class StoreSubjectRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() && $this->user()->role === 'directeur';
    }

    public function rules(): array
    {
        return [
            'code' => ['required', 'string', 'max:20', 'unique:subjects,code'],
            'name' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string', 'max:1000'],
            'coefficient' => ['required', 'numeric', 'min:0.5', 'max:20'],
        ];
    }

    public function messages(): array
    {
        return [
            'code.required' => 'Le code matière est obligatoire.',
            'code.unique' => 'Ce code matière existe déjà.',
            'name.required' => 'L\'intitulé de la matière est obligatoire.',
            'coefficient.required' => 'Le coefficient est obligatoire.',
        ];
    }

    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Erreur de validation de la matière.',
            'errors' => $validator->errors(),
        ], 422));
    }
}
