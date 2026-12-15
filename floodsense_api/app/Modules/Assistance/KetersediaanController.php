<?php

namespace App\Modules\Assistance;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class KetersediaanController
{
    // GET /relawan/ketersediaan
    public function show(Request $request, KetersediaanService $service): JsonResponse
    {
        return $this->respons('Ketersediaan relawan', $service->lihat($request->user()));
    }

    // PUT /relawan/ketersediaan
    public function update(UbahKetersediaanRequest $request, KetersediaanService $service): JsonResponse
    {
        try {
            $profil = $service->ubah(
                $request->user(),
                $request->validated('status_ketersediaan'),
                $request->validated('latitude_terkini') !== null ? (float) $request->validated('latitude_terkini') : null,
                $request->validated('longitude_terkini') !== null ? (float) $request->validated('longitude_terkini') : null,
            );
        } catch (RelawanSedangBertugasException $e) {
            return response()->json(['success' => false, 'message' => $e->getMessage()], 409);
        }

        return $this->respons('Ketersediaan diperbarui', $profil);
    }

    private function respons(string $pesan, ProfilRelawan $profil): JsonResponse
    {
        return response()->json([
            'success' => true,
            'message' => $pesan,
            'data' => [
                'status_ketersediaan' => $profil->status_ketersediaan,
                'latitude_terkini' => $profil->latitude_terkini,
                'longitude_terkini' => $profil->longitude_terkini,
            ],
        ]);
    }
}
