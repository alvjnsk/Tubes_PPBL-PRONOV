<?php

namespace Tests\Feature;

use App\Models\User;
use App\Modules\Assistance\MatchingService;
use App\Modules\Assistance\PermintaanBantuan;
use App\Modules\Assistance\ProfilRelawan;
use Database\Seeders\DataUjiSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class KetersediaanRelawanTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo('2026-12-10 07:30:00');
        $this->seed(DataUjiSeeder::class);
    }

    private function masuk(string $akun): User
    {
        $user = User::where('email', "{$akun}@floodsense.test")->sole();
        Sanctum::actingAs($user);

        return $user;
    }

    private function relawanBaru(): User
    {
        $user = new User(['name' => 'Relawan Baru', 'email' => 'baru@floodsense.test', 'password' => 'password123']);
        $user->role = 'relawan';
        $user->save();
        Sanctum::actingAs($user);

        return $user;
    }

    private function permintaan(): PermintaanBantuan
    {
        return PermintaanBantuan::create([
            'id_user' => User::where('email', 'warga1@floodsense.test')->value('id'),
            'kode_permintaan' => 'FS-2612-0099', 'jumlah_orang' => 5, 'kategori_bantuan' => 'evakuasi',
            'latitude' => -6.9567, 'longitude' => 107.6935, 'kecamatan' => 'Gedebage',
            'skor_prioritas' => 77, 'tingkat_prioritas' => 'Darurat', 'status_bantuan' => 'Permintaan Diterima',
        ]);
    }

    public function test_baca_ketersediaan_tanpa_profil_memberi_nilai_awal(): void
    {
        $user = $this->relawanBaru();

        $this->getJson('/api/relawan/ketersediaan')
            ->assertOk()
            ->assertJsonPath('data', ['status_ketersediaan' => 'Tidak Tersedia', 'latitude_terkini' => null, 'longitude_terkini' => null]);

        $this->assertSame(0, ProfilRelawan::where('id_user', $user->id)->count());
    }

    public function test_profil_dibuat_otomatis_saat_pertama_kali_mengatur_ketersediaan(): void
    {
        $user = $this->relawanBaru();

        $this->putJson('/api/relawan/ketersediaan', [
            'status_ketersediaan' => 'Tersedia', 'latitude_terkini' => -6.9387, 'longitude_terkini' => 107.6935,
        ])->assertOk()->assertJsonPath('data.status_ketersediaan', 'Tersedia');

        $profil = ProfilRelawan::where('id_user', $user->id)->sole();
        $this->assertSame(['Tersedia', -6.9387, 107.6935], [$profil->status_ketersediaan, $profil->latitude_terkini, $profil->longitude_terkini]);

        // Profil otomatis belum berisi keahlian: hanya cadangan, jadi kalah dari relawan yang cocok di data uji.
        $this->assertCount(0, (new MatchingService)->cari($this->permintaan())->filter(fn ($k) => $k['profil']->id_user === $user->id));
    }

    public function test_relawan_tersedia_dengan_lokasi_valid_lalu_dipilih_matching(): void
    {
        // relawan3 (evakuasi, penyelamatan) berstatus Tidak Tersedia di data uji.
        $relawan3 = $this->masuk('relawan3');
        $p = $this->permintaan();
        $ids = fn () => (new MatchingService)->cari($p)->map(fn ($k) => $k['profil']->id_user)->all();
        $this->assertNotContains($relawan3->id, $ids());

        $this->getJson('/api/relawan/ketersediaan')->assertJsonPath('data.status_ketersediaan', 'Tidak Tersedia');
        $this->putJson('/api/relawan/ketersediaan', [
            'status_ketersediaan' => 'Tersedia', 'latitude_terkini' => -6.9567, 'longitude_terkini' => 107.6935,
        ])->assertOk();
        $this->getJson('/api/relawan/ketersediaan')
            ->assertJsonPath('data.status_ketersediaan', 'Tersedia')
            ->assertJsonPath('data.latitude_terkini', -6.9567);

        // Tepat di lokasi permintaan: jarak 0, jadi kandidat teratas.
        $this->assertSame($relawan3->id, $ids()[0]);
        $this->assertSame($relawan3->id, (new MatchingService)->tawarkan($p)->id_user);

        // Mematikan ketersediaan: tidak dipilih lagi.
        $this->putJson('/api/relawan/ketersediaan', ['status_ketersediaan' => 'Tidak Tersedia'])
            ->assertOk()
            ->assertJsonPath('data.latitude_terkini', -6.9567);
        $this->assertNotContains($relawan3->id, $ids());
    }

    public static function lokasiSalah(): array
    {
        return [
            'di luar kota' => [['latitude_terkini' => -7.2, 'longitude_terkini' => 107.9], ['latitude_terkini', 'longitude_terkini']],
            'lintang di luar' => [['latitude_terkini' => -6.5, 'longitude_terkini' => 107.6], ['latitude_terkini']],
            'tanpa lokasi' => [[], ['latitude_terkini', 'longitude_terkini']],
            'bukan angka' => [['latitude_terkini' => 'abc', 'longitude_terkini' => 107.6], ['latitude_terkini']],
        ];
    }

    #[DataProvider('lokasiSalah')]
    public function test_lokasi_tidak_valid_saat_tersedia_ditolak_422(array $lokasi, array $galat): void
    {
        $user = $this->masuk('relawan3');

        $this->putJson('/api/relawan/ketersediaan', ['status_ketersediaan' => 'Tersedia'] + $lokasi)
            ->assertUnprocessable()
            ->assertJsonPath('success', false)
            ->assertJsonValidationErrors($galat);

        $this->assertSame('Tidak Tersedia', ProfilRelawan::where('id_user', $user->id)->value('status_ketersediaan'));
    }

    public function test_pesan_lokasi_di_luar_kota(): void
    {
        $this->masuk('relawan3');

        $this->putJson('/api/relawan/ketersediaan', ['status_ketersediaan' => 'Tersedia', 'latitude_terkini' => -7.2, 'longitude_terkini' => 107.9])
            ->assertJsonPath('errors.latitude_terkini.0', 'Lokasi di luar Kota Bandung.');
    }

    public function test_status_selain_tersedia_dan_tidak_tersedia_ditolak_422(): void
    {
        $this->masuk('relawan3');

        foreach (['Bertugas', 'Aktif', ''] as $status) {
            $this->putJson('/api/relawan/ketersediaan', ['status_ketersediaan' => $status, 'latitude_terkini' => -6.95, 'longitude_terkini' => 107.69])
                ->assertUnprocessable()
                ->assertJsonValidationErrors('status_ketersediaan');
        }
        $this->putJson('/api/relawan/ketersediaan', [])->assertUnprocessable()->assertJsonValidationErrors('status_ketersediaan');
    }

    public function test_tidak_tersedia_boleh_tanpa_lokasi_dan_lokasi_lama_tetap(): void
    {
        $relawan = $this->masuk('relawan1'); // Tersedia dengan lokasi dari seeder

        $this->putJson('/api/relawan/ketersediaan', ['status_ketersediaan' => 'Tidak Tersedia'])
            ->assertOk()
            ->assertJsonPath('data.status_ketersediaan', 'Tidak Tersedia')
            ->assertJsonPath('data.latitude_terkini', -6.9387);
        $this->assertSame('Tidak Tersedia', ProfilRelawan::where('id_user', $relawan->id)->value('status_ketersediaan'));
    }

    public function test_relawan_bertugas_tidak_boleh_mengubah_status_409(): void
    {
        $relawan = $this->masuk('relawan1');
        ProfilRelawan::where('id_user', $relawan->id)->update(['status_ketersediaan' => 'Bertugas']);

        foreach (['Tersedia', 'Tidak Tersedia'] as $status) {
            $this->putJson('/api/relawan/ketersediaan', ['status_ketersediaan' => $status, 'latitude_terkini' => -6.95, 'longitude_terkini' => 107.69])
                ->assertConflict()
                ->assertJsonPath('success', false);
        }

        $profil = ProfilRelawan::where('id_user', $relawan->id)->sole();
        $this->assertSame(['Bertugas', -6.9387], [$profil->status_ketersediaan, $profil->latitude_terkini]);
        // Boleh dibaca.
        $this->getJson('/api/relawan/ketersediaan')->assertOk()->assertJsonPath('data.status_ketersediaan', 'Bertugas');
    }

    public function test_hanya_relawan_yang_boleh_403(): void
    {
        $badan = ['status_ketersediaan' => 'Tersedia', 'latitude_terkini' => -6.95, 'longitude_terkini' => 107.69];

        foreach (['warga1', 'admin'] as $akun) {
            $this->masuk($akun);
            $this->getJson('/api/relawan/ketersediaan')->assertForbidden();
            $this->putJson('/api/relawan/ketersediaan', $badan)->assertForbidden();
        }
    }

    public function test_tanpa_token_ditolak_401(): void
    {
        $this->getJson('/api/relawan/ketersediaan')->assertUnauthorized()->assertJsonPath('success', false);
        $this->putJson('/api/relawan/ketersediaan', [])->assertUnauthorized();
    }
}
