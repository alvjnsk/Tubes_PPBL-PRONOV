<?php

namespace App\Modules\Assistance;

use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PenugasanController
{
    // GET /penugasan: tawaran (Menunggu Respons) dan tugas aktif (Diterima) milik relawan.
    public function index(Request $request, PenugasanService $service): JsonResponse
    {
        $data = $service->daftar($request->user())->map(fn (PenugasanRelawan $t) => [
            'id_penugasan' => $t->id_penugasan,
            'status_penugasan' => $t->status_penugasan,
            'jarak_km' => $t->jarak_km,
            'skor_kecocokan' => $t->skor_kecocokan,
            'waktu_ditugaskan' => $t->waktu_ditugaskan->toIso8601String(),
            'permintaan' => [
                'kode_permintaan' => $t->permintaan->kode_permintaan,
                'status_bantuan' => $t->permintaan->status_bantuan,
                'tingkat_prioritas' => $t->permintaan->tingkat_prioritas,
                'skor_prioritas' => $t->permintaan->skor_prioritas,
                'kategori_bantuan' => explode(',', $t->permintaan->kategori_bantuan),
                'jumlah_orang' => $t->permintaan->jumlah_orang,
                'kondisi_rentan' => $t->permintaan->kondisi_rentan ? explode(',', $t->permintaan->kondisi_rentan) : [],
                'ketinggian_air' => $t->permintaan->ketinggian_air,
                'kecamatan' => $t->permintaan->kecamatan,
                'kelurahan' => $t->permintaan->kelurahan,
                'latitude' => $t->permintaan->latitude,
                'longitude' => $t->permintaan->longitude,
            ],
        ])->all();

        return response()->json(['success' => true, 'message' => 'Daftar penugasan', 'data' => $data]);
    }

    public function terima(Request $request, PenugasanService $service, string $id): JsonResponse
    {
        return $this->proses('Penugasan diterima', fn () => $service->terima((int) $id, $request->user()));
    }

    public function tolak(Request $request, PenugasanService $service, string $id): JsonResponse
    {
        return $this->proses('Penugasan ditolak', fn () => $service->tolak((int) $id, $request->user()));
    }

    public function berangkat(Request $request, PenugasanService $service, string $id): JsonResponse
    {
        return $this->proses('Status: dalam perjalanan', fn () => $service->berangkat((int) $id, $request->user()));
    }

    public function selesai(Request $request, PenugasanService $service, string $id): JsonResponse
    {
        return $this->proses('Penugasan selesai', fn () => $service->selesai((int) $id, $request->user()));
    }

    private function proses(string $pesan, callable $aksi): JsonResponse
    {
        try {
            $t = $aksi();
        } catch (ModelNotFoundException) {
            return response()->json(['success' => false, 'message' => 'Penugasan tidak ditemukan.'], 404);
        } catch (PenugasanBukanMilikException $e) {
            return response()->json(['success' => false, 'message' => $e->getMessage()], 403);
        } catch (StatusPenugasanTidakSesuaiException $e) {
            return response()->json([
                'success' => false,
                'message' => $e->getMessage(),
                'data' => ['status_penugasan' => $e->statusPenugasan, 'status_bantuan' => $e->statusBantuan],
            ], 409);
        }

        $permintaan = $t->permintaan()->firstOrFail();

        return response()->json([
            'success' => true,
            'message' => $pesan,
            'data' => [
                'id_penugasan' => $t->id_penugasan,
                'status_penugasan' => $t->status_penugasan,
                'kode_permintaan' => $permintaan->kode_permintaan,
                'status_bantuan' => $permintaan->status_bantuan,
            ],
        ]);
    }
}
