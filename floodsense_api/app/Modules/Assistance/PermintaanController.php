<?php

namespace App\Modules\Assistance;

use Illuminate\Http\JsonResponse;

class PermintaanController
{
    public function store(StorePermintaanRequest $request, PermintaanService $service): JsonResponse
    {
        try {
            $hasil = $service->kirim($request->user(), $request->validated());
        } catch (PermintaanAktifException $e) {
            return response()->json([
                'success' => false,
                'message' => $e->getMessage(),
                'data' => ['kode_permintaan' => $e->kodePermintaan],
            ], 409);
        }

        $p = $hasil['permintaan'];

        return response()->json([
            'success' => true,
            'message' => 'Permintaan terkirim',
            'data' => [
                'kode_permintaan' => $p->kode_permintaan,
                'status_bantuan' => $p->status_bantuan,
                'skor_prioritas' => $p->skor_prioritas,
                'tingkat_prioritas' => $p->tingkat_prioritas,
                'ketinggian_air' => $p->ketinggian_air,
                'sensor' => $hasil['sensor']?->nama_lokasi,
                'rincian_skor' => $hasil['rincian'],
            ],
        ], 201);
    }
}
