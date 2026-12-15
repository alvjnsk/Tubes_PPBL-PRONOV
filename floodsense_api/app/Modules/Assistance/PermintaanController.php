<?php

namespace App\Modules\Assistance;

use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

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

    // GET /permintaan/saya (warga): permintaan terbaru milik sendiri, atau data null.
    public function saya(Request $request, PermintaanService $service): JsonResponse
    {
        $p = $service->terbaruMilik($request->user());

        if ($p === null) {
            return response()->json(['success' => true, 'message' => 'Belum ada permintaan', 'data' => null]);
        }

        $tugas = $service->penugasanDiterima($p);

        return response()->json([
            'success' => true,
            'message' => 'Permintaan terbaru',
            'data' => [
                'kode_permintaan' => $p->kode_permintaan,
                'status_bantuan' => $p->status_bantuan,
                'tingkat_prioritas' => $p->tingkat_prioritas,
                'skor_prioritas' => $p->skor_prioritas,
                'jumlah_orang' => $p->jumlah_orang,
                'kategori_bantuan' => explode(',', $p->kategori_bantuan),
                'kondisi_rentan' => $p->kondisi_rentan ? explode(',', $p->kondisi_rentan) : [],
                'kecamatan' => $p->kecamatan,
                'kelurahan' => $p->kelurahan,
                'ketinggian_air' => $p->ketinggian_air,
                'dibuat_pada' => $p->dibuat_pada->toIso8601String(),
                'riwayat' => $p->riwayat->map(fn (RiwayatStatus $r) => [
                    'status' => $r->status,
                    'catatan' => $r->catatan,
                    'waktu' => $r->dibuat_pada->toIso8601String(),
                ])->all(),
                // Hanya nama dan jarak; tidak ada nomor HP atau email relawan.
                'relawan' => $tugas ? ['nama' => $tugas->relawan->name, 'jarak_km' => $tugas->jarak_km] : null,
            ],
        ]);
    }

    // GET /permintaan/antrean (admin)
    public function antrean(PermintaanService $service): JsonResponse
    {
        $halaman = $service->antrean();

        return response()->json([
            'success' => true,
            'message' => 'Antrean verifikasi',
            'data' => $halaman->getCollection()->map(fn (PermintaanBantuan $p) => [
                'id_bantuan' => $p->id_bantuan,
                'kode_permintaan' => $p->kode_permintaan,
                'status_bantuan' => $p->status_bantuan,
                'skor_prioritas' => $p->skor_prioritas,
                'tingkat_prioritas' => $p->tingkat_prioritas,
                'jumlah_orang' => $p->jumlah_orang,
                'kategori_bantuan' => explode(',', $p->kategori_bantuan),
                'kondisi_rentan' => $p->kondisi_rentan ? explode(',', $p->kondisi_rentan) : [],
                'deskripsi' => $p->deskripsi,
                'latitude' => $p->latitude,
                'longitude' => $p->longitude,
                'kecamatan' => $p->kecamatan,
                'kelurahan' => $p->kelurahan,
                'ketinggian_air' => $p->ketinggian_air,
                'dibuat_pada' => $p->dibuat_pada->toIso8601String(),
                'warga' => ['name' => $p->user->name, 'phone' => $p->user->phone],
            ])->all(),
            'meta' => [
                'page' => $halaman->currentPage(),
                'per_page' => $halaman->perPage(),
                'total' => $halaman->total(),
                'last_page' => $halaman->lastPage(),
            ],
        ]);
    }

    // POST /permintaan/{id}/verifikasi (admin)
    public function verifikasi(Request $request, PermintaanService $service, string $id): JsonResponse
    {
        return $this->proses('Permintaan diverifikasi', fn () => $service->verifikasi((int) $id, $request->user()));
    }

    // POST /permintaan/{id}/tolak (admin); alasan boleh dikosongkan
    public function tolak(Request $request, PermintaanService $service, string $id): JsonResponse
    {
        $validator = Validator::make($request->all(), ['alasan' => ['nullable', 'string', 'max:500']], [
            'alasan.max' => 'Alasan maksimal 500 karakter.',
            'alasan.string' => 'Alasan harus berupa teks.',
        ]);
        if ($validator->fails()) {
            return response()->json(['success' => false, 'message' => 'Data tidak valid', 'errors' => $validator->errors()], 422);
        }

        return $this->proses('Permintaan ditolak', fn () => $service->tolak((int) $id, $request->user(), $request->input('alasan')));
    }

    private function proses(string $pesan, callable $aksi): JsonResponse
    {
        try {
            $p = $aksi();
        } catch (ModelNotFoundException) {
            return response()->json(['success' => false, 'message' => 'Permintaan tidak ditemukan.'], 404);
        } catch (StatusBukanMenungguException $e) {
            return response()->json([
                'success' => false,
                'message' => $e->getMessage(),
                'data' => ['kode_permintaan' => $e->kodePermintaan, 'status_bantuan' => $e->statusSekarang],
            ], 422);
        }

        return response()->json([
            'success' => true,
            'message' => $pesan,
            'data' => ['kode_permintaan' => $p->kode_permintaan, 'status_bantuan' => $p->status_bantuan],
        ]);
    }
}
