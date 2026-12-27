<?php

namespace App\Modules\Assistance;

use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Rule;

class StorePermintaanRequest extends FormRequest
{
    public function rules(): array
    {
        $batas = config('floodsense.batas_kota');

        return [
            'jumlah_orang' => ['required', 'integer', 'min:1', 'max:1000'],
            'kategori_bantuan' => ['required', 'array', 'min:1'],
            'kategori_bantuan.*' => ['required', 'distinct', Rule::in(PermintaanBantuan::KATEGORI)],
            'kondisi_rentan' => ['nullable', 'array'],
            'kondisi_rentan.*' => ['required', 'distinct', Rule::in(PermintaanBantuan::KONDISI_RENTAN)],
            'latitude' => ['required', 'numeric', 'between:'.implode(',', $batas['lat'])],
            'longitude' => ['required', 'numeric', 'between:'.implode(',', $batas['lng'])],
            'kecamatan' => ['required', 'string', 'max:50'],
            'kelurahan' => ['nullable', 'string', 'max:50'],
            'deskripsi' => ['nullable', 'string', 'max:500'],
        ];
    }

    public function messages(): array
    {
        return [
            'jumlah_orang.required' => 'Jumlah orang wajib diisi.',
            'jumlah_orang.integer' => 'Jumlah orang harus berupa angka bulat.',
            'jumlah_orang.min' => 'Jumlah orang minimal 1.',
            'jumlah_orang.max' => 'Jumlah orang maksimal 1000.',
            'kategori_bantuan.required' => 'Pilih minimal satu kategori bantuan.',
            'kategori_bantuan.array' => 'Kategori bantuan harus berupa daftar.',
            'kategori_bantuan.*.in' => 'Kategori bantuan tidak dikenal.',
            'kategori_bantuan.*.distinct' => 'Kategori bantuan tidak boleh berulang.',
            'kondisi_rentan.array' => 'Kondisi rentan harus berupa daftar.',
            'kondisi_rentan.*.in' => 'Kondisi rentan tidak dikenal.',
            'kondisi_rentan.*.distinct' => 'Kondisi rentan tidak boleh berulang.',
            'latitude.required' => 'Lokasi wajib diisi.',
            'longitude.required' => 'Lokasi wajib diisi.',
            'latitude.numeric' => 'Lokasi tidak valid.',
            'longitude.numeric' => 'Lokasi tidak valid.',
            'latitude.between' => 'Lokasi di luar Kota Bandung.',
            'longitude.between' => 'Lokasi di luar Kota Bandung.',
            'kecamatan.required' => 'Kecamatan wajib diisi.',
            'kecamatan.max' => 'Kecamatan maksimal 50 karakter.',
            'kelurahan.max' => 'Kelurahan maksimal 50 karakter.',
            'deskripsi.max' => 'Catatan maksimal 500 karakter.',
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
