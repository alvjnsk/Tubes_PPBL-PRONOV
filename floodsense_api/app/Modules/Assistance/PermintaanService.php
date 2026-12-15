<?php

namespace App\Modules\Assistance;

use App\Models\User;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

class PermintaanService
{
    public function __construct(
        private SawService $saw,
        private SensorService $sensor,
        private KodePermintaanService $kode,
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
            ->where('status_bantuan', '!=', PermintaanBantuan::SELESAI)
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
            'dibuat_pada' => $waktu,
        ]);

        // id_user kosong: status pertama ditetapkan oleh sistem.
        $permintaan->riwayat()->create(['status' => PermintaanBantuan::DITERIMA, 'dibuat_pada' => $waktu]);

        return ['permintaan' => $permintaan, 'sensor' => $bacaan['sensor'] ?? null, 'rincian' => $hasil['rincian']];
    }
}
