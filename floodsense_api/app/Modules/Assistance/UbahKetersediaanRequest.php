<?php

namespace App\Modules\Assistance;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

class UbahKetersediaanRequest extends FormRequest
{
    public function rules(): array
    {
        $batas = config('floodsense.batas_kota');
        // Lokasi wajib saat Tersedia agar relawan bisa dicocokkan.
        $wajib = Rule::requiredIf(fn () => $this->input('status_ketersediaan') === ProfilRelawan::TERSEDIA);

        return [
            // Bertugas hanya diatur sistem saat relawan menerima tugas.
            'status_ketersediaan' => ['required', Rule::in([ProfilRelawan::TERSEDIA, ProfilRelawan::TIDAK_TERSEDIA])],
            'latitude_terkini' => [$wajib, 'nullable', 'numeric', 'between:'.implode(',', $batas['lat'])],
            'longitude_terkini' => [$wajib, 'nullable', 'numeric', 'between:'.implode(',', $batas['lng'])],
        ];
    }

    public function messages(): array
    {
        return [
            'status_ketersediaan.required' => 'Status ketersediaan wajib diisi.',
            'status_ketersediaan.in' => 'Status hanya boleh Tersedia atau Tidak Tersedia.',
            'latitude_terkini.required' => 'Lokasi wajib diisi saat Tersedia.',
            'longitude_terkini.required' => 'Lokasi wajib diisi saat Tersedia.',
            'latitude_terkini.numeric' => 'Lokasi tidak valid.',
            'longitude_terkini.numeric' => 'Lokasi tidak valid.',
            'latitude_terkini.between' => 'Lokasi di luar Kota Bandung.',
            'longitude_terkini.between' => 'Lokasi di luar Kota Bandung.',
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
