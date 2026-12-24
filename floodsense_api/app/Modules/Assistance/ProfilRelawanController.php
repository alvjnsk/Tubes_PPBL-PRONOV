<?php

namespace App\Modules\Assistance;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProfilRelawanController
{
    // GET /relawan/profil
    public function show(Request $request, KetersediaanService $service): JsonResponse
    {
        return $this->respons('Profil relawan', $service->lihat($request->user()));
    }

    // PUT /relawan/profil: hanya keahlian dan kecamatan; status dan lokasi tidak disentuh.
    public function update(LengkapiProfilRequest $request): JsonResponse
    {
        // Urutan baku, dipisah koma, sama dengan yang dibaca MatchingService.
        $keahlian = array_intersect(PermintaanBantuan::KATEGORI, $request->validated('keahlian'));

        $profil = ProfilRelawan::updateOrCreate(['id_user' => $request->user()->getKey()], [
            'keahlian' => implode(',', $keahlian),
            'kecamatan' => $request->validated('kecamatan'),
        ]);

        return $this->respons('Profil disimpan', $profil);
    }

    private function respons(string $pesan, ProfilRelawan $profil): JsonResponse
    {
        return response()->json([
            'success' => true,
            'message' => $pesan,
            'data' => [
                'keahlian' => $profil->keahlian ? explode(',', $profil->keahlian) : [],
                'kecamatan' => $profil->kecamatan,
                'status_ketersediaan' => $profil->status_ketersediaan,
                'latitude' => $profil->latitude_terkini,
                'longitude' => $profil->longitude_terkini,
                'profil_lengkap' => filled($profil->keahlian) && filled($profil->kecamatan),
            ],
        ]);
    }
}
