<?php

namespace App\Modules\Assistance;

use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Cache;

/**
 * Pencocokan relawan (docs/01-PRD.md, "Pencocokan relawan").
 * Hanya mencari dan menawarkan; status relawan dan permintaan diubah saat relawan menerima.
 */
class MatchingService
{
    /**
     * Kandidat terbaik lebih dulu. Keahlian adalah prioritas, bukan syarat. Tingkat dicoba berurutan
     * dan pencarian berhenti di tingkat pertama yang ada kandidatnya:
     *   1. keahlian mencakup kebutuhan utama, jarak <= radius pertama
     *   2. keahlian mencakup kebutuhan utama, jarak <= radius perluasan
     *   3. relawan mana pun (keahlian cocok atau tidak, juga yang kosong), jarak <= radius pertama
     *   4. relawan mana pun, jarak <= radius perluasan
     * Kedua radius dibaca dari config.
     *
     * @return Collection<int, array{profil: ProfilRelawan, jarak_km: float, skor_kecocokan: float}>
     */
    public function cari(PermintaanBantuan $permintaan): Collection
    {
        $diminta = $this->daftar($permintaan->kategori_bantuan);
        if ($diminta === []) {
            return collect();
        }
        $utama = $diminta[0];

        $bertugas = fn ($q) => $q->select('id_user')->from('penugasan_relawan')
            ->whereIn('status_penugasan', [PenugasanRelawan::MENUNGGU, PenugasanRelawan::DITERIMA]);
        $pernahDitawari = fn ($q) => $q->select('id_user')->from('penugasan_relawan')
            ->where('id_bantuan', $permintaan->getKey());

        $kandidat = ProfilRelawan::where('status_ketersediaan', ProfilRelawan::TERSEDIA)
            ->whereNotNull('latitude_terkini')
            ->whereNotNull('longitude_terkini')
            ->whereNotIn('id_user', $bertugas)
            ->whereNotIn('id_user', $pernahDitawari)
            ->get()
            ->map(fn (ProfilRelawan $p) => [
                'profil' => $p,
                // Keahlian mencakup kebutuhan utama (kategori pertama); keahlian kosong berarti tidak cocok.
                'cocok' => in_array($utama, $this->daftar($p->keahlian), true),
                'jarak' => Haversine::km(
                    (float) $permintaan->latitude, (float) $permintaan->longitude,
                    $p->latitude_terkini, $p->longitude_terkini,
                ),
            ]);

        $radius = (float) config('floodsense.matching_radius_km');
        $radiusMaks = (float) config('floodsense.matching_radius_maks_km');

        foreach ([true, false] as $hanyaCocok) {
            foreach (array_unique([$radius, max($radius, $radiusMaks)]) as $batas) {
                $dalam = $kandidat->filter(fn (array $k) => $k['jarak'] <= $batas && (! $hanyaCocok || $k['cocok']));
                if ($dalam->isNotEmpty()) {
                    return $dalam
                        ->map(fn (array $k) => [
                            'profil' => $k['profil'],
                            'jarak_km' => round($k['jarak'], 2),
                            'skor_kecocokan' => $this->skor($diminta, $this->daftar($k['profil']->keahlian), $k['jarak'], $batas),
                        ])
                        ->sort(fn (array $a, array $b) => [$b['skor_kecocokan'], $a['jarak_km'], $a['profil']->id_user]
                            <=> [$a['skor_kecocokan'], $b['jarak_km'], $b['profil']->id_user])
                        ->values();
                }
            }
        }

        return collect();
    }

    /**
     * Satu penugasan (Menunggu Respons) untuk kandidat terbaik; null jika tidak ada kandidat, masih ada
     * penugasan aktif, atau permintaan belum/tidak lagi berstatus Permintaan Diterima.
     */
    public function tawarkan(PermintaanBantuan $permintaan): ?PenugasanRelawan
    {
        // Satu per satu: mencegah satu relawan atau satu permintaan ditawari dua kali bersamaan.
        return Cache::lock('tawarkan-relawan', 10)
            ->betweenBlockedAttemptsSleepFor(20)
            ->block(10, function () use ($permintaan) {
                // Pengaman: hanya permintaan yang sudah diverifikasi. Status dibaca ulang dari database
                // karena model yang dikirim pemanggil bisa sudah basi.
                if (PermintaanBantuan::whereKey($permintaan->getKey())->value('status_bantuan') !== PermintaanBantuan::DITERIMA) {
                    return null;
                }

                // Dicek di dalam kunci: verifikasi, tolak, dan scheduler bisa memanggil bersamaan.
                $aktif = PenugasanRelawan::where('id_bantuan', $permintaan->getKey())
                    ->whereIn('status_penugasan', [PenugasanRelawan::MENUNGGU, PenugasanRelawan::DITERIMA])
                    ->exists();
                if ($aktif) {
                    return null;
                }

                $terbaik = $this->cari($permintaan)->first();
                if ($terbaik === null) {
                    return null;
                }

                return PenugasanRelawan::create([
                    'id_bantuan' => $permintaan->getKey(),
                    'id_user' => $terbaik['profil']->id_user,
                    'jarak_km' => $terbaik['jarak_km'],
                    'skor_kecocokan' => $terbaik['skor_kecocokan'],
                    'status_penugasan' => PenugasanRelawan::MENUNGGU,
                    'waktu_ditugaskan' => now(),
                ]);
            });
    }

    // cocok = 100 * (0,5 * dikuasai/diminta + 0,5 * (1 - jarak/radius))
    private function skor(array $diminta, array $keahlian, float $jarakKm, float $radiusKm): float
    {
        $dikuasai = count(array_intersect($diminta, $keahlian));
        $kategori = $dikuasai / count($diminta);
        $dekat = max(0.0, 1 - $jarakKm / $radiusKm);

        return round(100 * (0.5 * $kategori + 0.5 * $dekat), 2);
    }

    /** @return list<string> */
    private function daftar(?string $isi): array
    {
        return array_values(array_unique(array_filter(array_map('trim', explode(',', (string) $isi)))));
    }
}
