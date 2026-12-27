<?php

namespace App\Modules\Assistance;

use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Throwable;

class PermintaanService
{
    public function __construct(
        private SawService $saw,
        private SensorService $sensor,
        private KodePermintaanService $kode,
        private MatchingService $matching,
    ) {}

    /**
     * @param  array<string, mixed>  $data  Isian yang sudah divalidasi.
     * @return array{permintaan: PermintaanBantuan, sensor: ?Sensor, rincian: array<string, int>}
     *
     * @throws PermintaanAktifException
     */
    public function kirim(User $warga, array $data): array
    {
        // Antre satu per satu agar nomor urut kode tidak diperebutkan. Kunci
        // dilepas setelah transaksi commit.
        return Cache::lock('kirim-permintaan', 10)
            ->betweenBlockedAttemptsSleepFor(20)
            ->block(10, fn () => retry(
                // Cadangan jika kunci kedaluwarsa: indeks unik menolak kode ganda.
                3,
                fn () => DB::transaction(fn () => $this->simpan($warga, $data), 3),
                20,
                fn ($e) => $e instanceof UniqueConstraintViolationException,
            ));
    }

    private function simpan(User $warga, array $data): array
    {
        // Kunci baris warga agar dua kiriman bersamaan tidak sama-sama lolos.
        User::whereKey($warga->getKey())->lockForUpdate()->first();

        $aktif = PermintaanBantuan::where('id_user', $warga->getKey())
            ->whereNotIn('status_bantuan', PermintaanBantuan::TUTUP)
            ->value('kode_permintaan');
        if ($aktif !== null) {
            throw new PermintaanAktifException($aktif);
        }

        $waktu = now();
        $kategori = $this->saw->urutkanKategori($data['kategori_bantuan']);
        $kondisi = $data['kondisi_rentan'] ?? [];
        $bacaan = $this->sensor->terdekat((float) $data['latitude'], (float) $data['longitude']);
        $air = $bacaan['ketinggian_air'] ?? null;
        $hasil = $this->saw->hitung((int) $data['jumlah_orang'], $kondisi, $kategori, $air, 0);

        $permintaan = PermintaanBantuan::create([
            'id_user' => $warga->getKey(),
            'id_sensor' => $bacaan ? $bacaan['sensor']->id_sensor : null,
            'kode_permintaan' => $this->kode->berikutnya($waktu),
            'jumlah_orang' => $data['jumlah_orang'],
            'kondisi_rentan' => implode(',', $kondisi) ?: null,
            'kategori_bantuan' => implode(',', $kategori),
            'deskripsi' => $data['deskripsi'] ?? null,
            'latitude' => $data['latitude'],
            'longitude' => $data['longitude'],
            'kecamatan' => $data['kecamatan'],
            'kelurahan' => $data['kelurahan'] ?? null,
            'ketinggian_air' => $air,
            'skor_prioritas' => $hasil['skor'],
            'tingkat_prioritas' => $hasil['tingkat'],
            'status_bantuan' => PermintaanBantuan::MENUNGGU,
            'dibuat_pada' => $waktu,
        ]);

        // id_user kosong: status pertama ditetapkan oleh sistem.
        $permintaan->riwayat()->create(['status' => PermintaanBantuan::MENUNGGU, 'dibuat_pada' => $waktu]);

        return ['permintaan' => $permintaan, 'sensor' => $bacaan['sensor'] ?? null, 'rincian' => $hasil['rincian']];
    }

    /** Permintaan terbaru milik warga beserta riwayat statusnya (urut waktu), atau null. */
    public function terbaruMilik(User $warga): ?PermintaanBantuan
    {
        return PermintaanBantuan::where('id_user', $warga->getKey())
            ->orderByDesc('dibuat_pada')
            ->orderByDesc('id_bantuan')
            ->with(['riwayat' => fn ($q) => $q->orderBy('dibuat_pada')->orderBy('id_riwayat')])
            ->first();
    }

    /** Penugasan relawan yang sudah menerima (Diterima, atau Selesai setelah permintaan tuntas). */
    public function penugasanDiterima(PermintaanBantuan $permintaan): ?PenugasanRelawan
    {
        return $permintaan->penugasan()
            ->with('relawan:id,name')
            ->whereIn('status_penugasan', [PenugasanRelawan::DITERIMA, PenugasanRelawan::SELESAI])
            ->latest('id_penugasan')
            ->first();
    }

    /** Permintaan yang menunggu verifikasi: skor tertinggi dulu, lalu yang paling lama menunggu. */
    public function antrean(int $perHalaman = 20): LengthAwarePaginator
    {
        return PermintaanBantuan::with('user:id,name,phone')
            ->where('status_bantuan', PermintaanBantuan::MENUNGGU)
            ->orderByDesc('skor_prioritas')
            ->orderBy('dibuat_pada')
            ->orderBy('id_bantuan')
            ->paginate($perHalaman);
    }

    /**
     * @throws ModelNotFoundException
     * @throws StatusBukanMenungguException
     */
    public function verifikasi(int $id, User $admin): PermintaanBantuan
    {
        $permintaan = $this->ubahDariMenunggu($id, $admin, PermintaanBantuan::DITERIMA, null);

        // Di luar transaksi verifikasi: gagal mencari relawan tidak boleh membatalkannya.
        try {
            $this->matching->tawarkan($permintaan);
        } catch (Throwable $e) {
            report($e);
        }

        return $permintaan;
    }

    /**
     * @throws ModelNotFoundException
     * @throws StatusBukanMenungguException
     */
    public function tolak(int $id, User $admin, ?string $alasan = null): PermintaanBantuan
    {
        return $this->ubahDariMenunggu($id, $admin, PermintaanBantuan::DITOLAK, $alasan);
    }

    private function ubahDariMenunggu(int $id, User $admin, string $statusBaru, ?string $catatan): PermintaanBantuan
    {
        return DB::transaction(function () use ($id, $admin, $statusBaru, $catatan) {
            // Kunci baris agar dua admin tidak memproses permintaan yang sama.
            $permintaan = PermintaanBantuan::whereKey($id)->lockForUpdate()->firstOrFail();

            if ($permintaan->status_bantuan !== PermintaanBantuan::MENUNGGU) {
                throw new StatusBukanMenungguException($permintaan->kode_permintaan, $permintaan->status_bantuan);
            }

            $permintaan->update(['status_bantuan' => $statusBaru]);
            $permintaan->riwayat()->create([
                'id_user' => $admin->getKey(),
                'status' => $statusBaru,
                'catatan' => $catatan,
            ]);

            return $permintaan;
        });
    }
}
