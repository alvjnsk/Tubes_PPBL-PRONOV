<?php

namespace App\Modules\Assistance;

use InvalidArgumentException;

/**
 * Skor prioritas SAW (docs/01-PRD.md, "Skor prioritas").
 * Nilai tiap kriteria x = 1..5 (0 jika data tidak ada), skor = jumlah bobot * x / 5.
 */
class SawService
{
    // Bobot dalam poin (total 100), semuanya habis dibagi 5 sehingga skor selalu bulat.
    private const BOBOT = ['C1' => 15, 'C2' => 25, 'C3' => 25, 'C4' => 20, 'C5' => 15];

    private const NILAI_KATEGORI = [
        'makanan' => 1, 'air_bersih' => 2, 'obat' => 3, 'evakuasi' => 4, 'penyelamatan' => 5,
    ];

    private const BATAS_DARURAT = 70;

    private const BATAS_TINGGI = 45;

    /**
     * Kondisi rentan dan kategori boleh berupa array atau string dipisah koma.
     *
     * @return array{skor: float, tingkat: string, rincian: array<string, int>}
     */
    public function hitung(
        int $jumlahOrang,
        array|string|null $kondisiRentan,
        array|string $kategori,
        ?float $ketinggianAir,
        int $menitTunggu,
    ): array {
        $kategori = $this->daftar($kategori);

        $nilai = [
            'C1' => $this->nilaiJumlahOrang($jumlahOrang),
            'C2' => $this->nilaiKondisiRentan($this->daftar($kondisiRentan)),
            'C3' => $this->nilaiKategori($kategori),
            'C4' => $this->nilaiKetinggianAir($ketinggianAir),
            'C5' => $this->nilaiWaktuTunggu($menitTunggu),
        ];

        $rincian = [];
        foreach ($nilai as $kode => $x) {
            $rincian[$kode] = intdiv(self::BOBOT[$kode] * $x, 5);
        }
        $skor = array_sum($rincian);

        return [
            'skor' => (float) $skor,
            'tingkat' => $this->tingkat($skor, $kategori),
            'rincian' => $rincian,
        ];
    }

    // Kategori bernilai tertinggi di depan: itulah kebutuhan utama.
    public function urutkanKategori(array $kategori): array
    {
        usort($kategori, fn (string $a, string $b) => self::NILAI_KATEGORI[$b] <=> self::NILAI_KATEGORI[$a]);

        return $kategori;
    }

    private function tingkat(int $skor, array $kategori): string
    {
        // Penyelamatan selalu Darurat; skornya tetap apa adanya untuk urutan.
        if (in_array('penyelamatan', $kategori, true) || $skor >= self::BATAS_DARURAT) {
            return 'Darurat';
        }

        return $skor >= self::BATAS_TINGGI ? 'Tinggi' : 'Sedang';
    }

    private function daftar(array|string|null $isi): array
    {
        $isi = is_string($isi) ? explode(',', $isi) : (array) $isi;

        return array_values(array_unique(array_filter(array_map('trim', $isi))));
    }

    private function nilaiJumlahOrang(int $jumlah): int
    {
        if ($jumlah < 1) {
            throw new InvalidArgumentException('Jumlah orang minimal 1.');
        }

        return match (true) {
            $jumlah === 1 => 1,
            $jumlah <= 3 => 2,
            $jumlah <= 6 => 3,
            $jumlah <= 10 => 4,
            default => 5,
        };
    }

    private function nilaiKondisiRentan(array $kondisi): int
    {
        return match (count($kondisi)) {
            0 => 1,
            1 => 3,
            default => 5,
        };
    }

    private function nilaiKategori(array $kategori): int
    {
        if ($kategori === [] || array_diff($kategori, array_keys(self::NILAI_KATEGORI)) !== []) {
            throw new InvalidArgumentException('Kategori bantuan kosong atau tidak dikenal.');
        }

        return max(array_map(fn (string $k) => self::NILAI_KATEGORI[$k], $kategori));
    }

    // Nilai pecahan di antara dua rentang (mis. 30,5 cm) masuk ke rentang di atasnya.
    private function nilaiKetinggianAir(?float $cm): int
    {
        return match (true) {
            $cm === null => 0,
            $cm < 10 => 1,
            $cm <= 30 => 2,
            $cm <= 50 => 3,
            $cm <= 80 => 4,
            default => 5,
        };
    }

    private function nilaiWaktuTunggu(int $menit): int
    {
        return match (true) {
            $menit < 15 => 1,
            $menit <= 30 => 2,
            $menit <= 60 => 3,
            $menit <= 120 => 4,
            default => 5,
        };
    }
}
