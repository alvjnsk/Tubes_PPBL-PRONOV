<?php

namespace App\Modules\Assistance;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

class LengkapiProfilRequest extends FormRequest
{
    public function rules(): array
    {
        return [
            'keahlian' => ['required', 'array', 'min:1'],
            'keahlian.*' => ['required', 'distinct', Rule::in(PermintaanBantuan::KATEGORI)],
            'kecamatan' => ['required', 'string', 'max:50'],
        ];
    }

    public function messages(): array
    {
        return [
            'keahlian.required' => 'Pilih minimal satu keahlian.',
            'keahlian.min' => 'Pilih minimal satu keahlian.',
            'keahlian.array' => 'Keahlian harus berupa daftar.',
            'keahlian.*.in' => 'Keahlian tidak dikenal.',
            'keahlian.*.distinct' => 'Keahlian tidak boleh berulang.',
            'kecamatan.required' => 'Kecamatan wajib diisi.',
            'kecamatan.string' => 'Kecamatan harus berupa teks.',
            'kecamatan.max' => 'Kecamatan maksimal 50 karakter.',
        ];
    }

    protected function failedValidation(Validator $validator): void
    {
        throw new HttpResponseException(response()->json([
            'success' => false,
            'message' => 'Data tidak valid',
            'errors' => $validator->errors(),
        ], 422));
    }
}
