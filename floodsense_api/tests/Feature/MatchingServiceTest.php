<?php

namespace Tests\Feature;

use App\Models\User;
use App\Modules\Assistance\MatchingService;
use App\Modules\Assistance\PenugasanRelawan;
use App\Modules\Assistance\PermintaanBantuan;
use App\Modules\Assistance\ProfilRelawan;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MatchingServiceTest extends TestCase
{
    use RefreshDatabase;

    private const LAT = -6.9567;

    private const LNG = 107.6935;

    private int $urut = 0;

    private function user(string $peran): User
    {
        $this->urut++;
        $user = new User(['name' => "Akun {$this->urut}", 'email' => "akun{$this->urut}@floodsense.test", 'password' => 'password123']);
        $user->role = $peran;
        $user->save();

        return $user;
    }

    private function permintaan(string $kategori = 'evakuasi'): PermintaanBantuan
    {
        return PermintaanBantuan::create([
            'id_user' => $this->user('warga')->id,
            'kode_permintaan' => 'FS-2612-'.sprintf('%04d', $this->urut),
            'jumlah_orang' => 5,
            'kategori_bantuan' => $kategori,
            'latitude' => self::LAT,
            'longitude' => self::LNG,
            'kecamatan' => 'Gedebage',
            'skor_prioritas' => 77,
            'tingkat_prioritas' => 'Darurat',
            'status_bantuan' => PermintaanBantuan::DITERIMA,
        ]);
    }

    // Selisih lintang 0,009 derajat = 1,0008 km dari lokasi permintaan.
    private function relawan(string $keahlian, float $selisihLintang, array $ganti = []): ProfilRelawan
    {
        return ProfilRelawan::create(array_merge([
            'id_user' => $this->user('relawan')->id,
            'keahlian' => $keahlian,
            'kecamatan' => 'Gedebage',
            'status_ketersediaan' => ProfilRelawan::TERSEDIA,
            'latitude_terkini' => self::LAT + $selisihLintang,
            'longitude_terkini' => self::LNG,
        ], $ganti));
    }

    private function tugas(ProfilRelawan $relawan, PermintaanBantuan $permintaan, string $status): PenugasanRelawan
    {
        return PenugasanRelawan::create([
            'id_bantuan' => $permintaan->id_bantuan,
            'id_user' => $relawan->id_user,
            'jarak_km' => 1,
            'skor_kecocokan' => 50,
            'status_penugasan' => $status,
        ]);
    }

    public function test_relawan_tidak_tersedia_atau_tanpa_koordinat_tidak_dipilih(): void
    {
        $this->relawan('evakuasi', 0.009, ['status_ketersediaan' => ProfilRelawan::BERTUGAS]);
        $this->relawan('evakuasi', 0.009, ['status_ketersediaan' => ProfilRelawan::TIDAK_TERSEDIA]);
        $this->relawan('evakuasi', 0.009, ['latitude_terkini' => null]);
        $this->relawan('evakuasi', 0.009, ['longitude_terkini' => null]);
        $p = $this->permintaan();

        $service = new MatchingService;
        $this->assertCount(0, $service->cari($p));
        $this->assertNull($service->tawarkan($p));
        $this->assertSame(0, PenugasanRelawan::count());
    }

    public function test_di_luar_5_km_tapi_dalam_10_km_dipilih_jika_tidak_ada_yang_lebih_dekat(): void
    {
        $jauh = $this->relawan('evakuasi', 0.054); // 6,0 km

        $hasil = (new MatchingService)->cari($this->permintaan());

        $this->assertCount(1, $hasil);
        $this->assertSame($jauh->id_user, $hasil[0]['profil']->id_user);
        $this->assertSame(6.0, $hasil[0]['jarak_km']);
        // Radius 10 km dipakai di rumus: 100 * (0,5 + 0,5 * (1 - 6,0045 / 10)) = 69,98
        $this->assertEqualsWithDelta(69.98, $hasil[0]['skor_kecocokan'], 0.01);
    }

    public function test_radius_diperluas_hanya_jika_radius_pertama_kosong(): void
    {
        $dekat = $this->relawan('evakuasi', 0.027); // 3,0 km
        $this->relawan('evakuasi', 0.054); // 6,0 km

        $hasil = (new MatchingService)->cari($this->permintaan());

        $this->assertSame([$dekat->id_user], $hasil->map(fn ($k) => $k['profil']->id_user)->all());
        $this->assertEqualsWithDelta(69.98, $hasil[0]['skor_kecocokan'], 0.01); // radius 5 km
    }

    public function test_di_luar_10_km_tidak_dipilih(): void
    {
        $this->relawan('evakuasi', 0.099); // 11,0 km
        $p = $this->permintaan();

        $this->assertCount(0, (new MatchingService)->cari($p));
        $this->assertNull((new MatchingService)->tawarkan($p));
    }

    public function test_radius_dibaca_dari_config(): void
    {
        config(['floodsense.matching_radius_km' => 1, 'floodsense.matching_radius_maks_km' => 2]);
        $this->relawan('evakuasi', 0.018); // 2,0015 km
        $this->assertCount(0, (new MatchingService)->cari($this->permintaan()));

        config(['floodsense.matching_radius_maks_km' => 2.5]);
        $this->assertCount(1, (new MatchingService)->cari($this->permintaan()));
    }

    public function test_relawan_dengan_skor_tertinggi_dipilih(): void
    {
        // Kebutuhan utama evakuasi, tambahan makanan.
        $p = $this->permintaan('evakuasi,makanan');
        $dekatSetengah = $this->relawan('evakuasi', 0.009); // 1,0 km, 1 dari 2 kategori: 64,99
        $jauhLengkap = $this->relawan('evakuasi,makanan', 0.027); // 3,0 km, 2 dari 2 kategori: 69,98

        $hasil = (new MatchingService)->cari($p);

        $this->assertSame([$jauhLengkap->id_user, $dekatSetengah->id_user], $hasil->map(fn ($k) => $k['profil']->id_user)->all());
        $this->assertEqualsWithDelta(69.98, $hasil[0]['skor_kecocokan'], 0.01);
        $this->assertEqualsWithDelta(64.99, $hasil[1]['skor_kecocokan'], 0.01);
    }

    public function test_keahlian_sama_maka_yang_lebih_dekat_menang(): void
    {
        $this->relawan('evakuasi', 0.027);
        $dekat = $this->relawan('evakuasi', 0.009);

        $hasil = (new MatchingService)->cari($this->permintaan());

        $this->assertSame($dekat->id_user, $hasil[0]['profil']->id_user);
        $this->assertEqualsWithDelta(89.99, $hasil[0]['skor_kecocokan'], 0.01);
    }

    public function test_keahlian_harus_mencakup_kebutuhan_utama(): void
    {
        $this->relawan('makanan,obat', 0.009);

        $this->assertCount(0, (new MatchingService)->cari($this->permintaan('evakuasi,makanan')));
    }

    public function test_relawan_yang_sudah_pernah_ditawari_tidak_ditawari_lagi(): void
    {
        $p = $this->permintaan();
        $pertama = $this->relawan('evakuasi', 0.009);
        $kedua = $this->relawan('evakuasi', 0.027);
        $service = new MatchingService;

        $tawaran1 = $service->tawarkan($p);
        $this->assertSame($pertama->id_user, $tawaran1->id_user);

        // Ditolak: relawan berikutnya yang ditawari, bukan relawan yang sama.
        $tawaran1->update(['status_penugasan' => PenugasanRelawan::DITOLAK]);
        $tawaran2 = $service->tawarkan($p);
        $this->assertSame($kedua->id_user, $tawaran2->id_user);

        // Kedaluwarsa juga dihitung "sudah pernah ditawari"; kandidat habis.
        $tawaran2->update(['status_penugasan' => PenugasanRelawan::KEDALUWARSA]);
        $this->assertNull($service->tawarkan($p));
        $this->assertSame(2, PenugasanRelawan::count());
    }

    public function test_relawan_yang_memegang_tugas_lain_tidak_dipilih(): void
    {
        $lain = $this->permintaan();
        $menunggu = $this->relawan('evakuasi', 0.009);
        $diterima = $this->relawan('evakuasi', 0.009);
        $bekas = $this->relawan('evakuasi', 0.027);
        $this->tugas($menunggu, $lain, PenugasanRelawan::MENUNGGU);
        $this->tugas($diterima, $lain, PenugasanRelawan::DITERIMA);
        $this->tugas($bekas, $lain, PenugasanRelawan::DITOLAK);

        $hasil = (new MatchingService)->cari($this->permintaan());

        $this->assertSame([$bekas->id_user], $hasil->map(fn ($k) => $k['profil']->id_user)->all());
    }

    public function test_tawarkan_membuat_penugasan_tanpa_mengubah_status(): void
    {
        $p = $this->permintaan();
        $relawan = $this->relawan('evakuasi', 0.018);

        $tugas = (new MatchingService)->tawarkan($p);

        $this->assertSame($p->id_bantuan, $tugas->id_bantuan);
        $this->assertSame($relawan->id_user, $tugas->id_user);
        $this->assertSame(PenugasanRelawan::MENUNGGU, $tugas->fresh()->status_penugasan);
        $this->assertEqualsWithDelta(2.0, $tugas->fresh()->jarak_km, 0.01);
        $this->assertEqualsWithDelta(79.98, $tugas->fresh()->skor_kecocokan, 0.01);
        $this->assertNull($tugas->fresh()->waktu_respon);

        $this->assertSame(ProfilRelawan::TERSEDIA, $relawan->fresh()->status_ketersediaan);
        $this->assertSame(PermintaanBantuan::DITERIMA, $p->fresh()->status_bantuan);
        $this->assertSame(0, $p->riwayat()->count());
    }
}
