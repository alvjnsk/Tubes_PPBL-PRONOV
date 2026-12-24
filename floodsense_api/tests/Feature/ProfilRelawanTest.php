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

class ProfilRelawanTest extends TestCase
{
    use RefreshDatabase;

    private const ISIAN = ['keahlian' => ['makanan'], 'kecamatan' => 'Sumur Bandung'];

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DataUjiSeeder::class);
    }

    private function relawanBaru(): User
    {
        $user = new User(['name' => 'Relawan Baru', 'email' => 'baru@floodsense.test', 'password' => 'password123']);
        $user->role = 'relawan';
        $user->save();
        Sanctum::actingAs($user);

        return $user;
    }

    public function test_profil_kosong_belum_lengkap_dan_tidak_membuat_baris(): void
    {
        $user = $this->relawanBaru();

        $this->getJson('/api/relawan/profil')->assertOk()->assertJsonPath('data', [
            'keahlian' => [], 'kecamatan' => null, 'status_ketersediaan' => 'Tidak Tersedia',
            'latitude' => null, 'longitude' => null, 'profil_lengkap' => false,
        ]);

        $this->assertSame(0, ProfilRelawan::where('id_user', $user->id)->count());
    }

    public function test_simpan_profil_lalu_relawan_bisa_dicocokkan(): void
    {
        $user = $this->relawanBaru();
        $this->putJson('/api/relawan/ketersediaan', [
            'status_ketersediaan' => 'Tersedia', 'latitude_terkini' => -6.9175, 'longitude_terkini' => 107.6191,
        ])->assertOk();

        $this->putJson('/api/relawan/profil', ['keahlian' => ['air_bersih', 'makanan'], 'kecamatan' => 'Sumur Bandung'])
            ->assertOk()
            ->assertJsonPath('data.keahlian', ['makanan', 'air_bersih'])
            ->assertJsonPath('data.status_ketersediaan', 'Tersedia')
            ->assertJsonPath('data.profil_lengkap', true);
        $this->getJson('/api/relawan/profil')->assertJsonPath('data.kecamatan', 'Sumur Bandung');

        $this->assertSame('makanan,air_bersih', ProfilRelawan::where('id_user', $user->id)->sole()->keahlian);

        $p = new PermintaanBantuan(['kategori_bantuan' => 'makanan', 'latitude' => -6.9175, 'longitude' => 107.6191]);
        $this->assertSame($user->id, (new MatchingService)->cari($p)->first()['profil']->id_user);
    }

    public function test_relawan_tanpa_profil_lengkap_tetap_bisa_dicocokkan_sebagai_cadangan(): void
    {
        $user = $this->relawanBaru();
        $this->putJson('/api/relawan/ketersediaan', [
            'status_ketersediaan' => 'Tersedia', 'latitude_terkini' => -6.9175, 'longitude_terkini' => 107.6191,
        ])->assertOk();
        $this->getJson('/api/relawan/profil')->assertJsonPath('data.profil_lengkap', false);
        $p = new PermintaanBantuan(['kategori_bantuan' => 'makanan', 'latitude' => -6.9175, 'longitude' => 107.6191]);
        $p->id_bantuan = 9999;
        $service = new MatchingService;
        $ids = fn () => $service->cari($p)->map(fn ($k) => $k['profil']->id_user)->all();

        // Selama masih ada relawan yang cocok di data uji, relawan tanpa keahlian tidak dipilih.
        $this->assertNotContains($user->id, $ids());

        // Tanpa relawan lain, dia dipilih meski keahlian dan kecamatan kosong.
        ProfilRelawan::where('id_user', '!=', $user->id)->update(['status_ketersediaan' => ProfilRelawan::TIDAK_TERSEDIA]);
        $this->assertSame([$user->id], $ids());
    }

    public function test_role_bukan_relawan_ditolak(): void
    {
        Sanctum::actingAs(User::where('email', 'warga1@floodsense.test')->sole());

        $this->getJson('/api/relawan/profil')->assertForbidden();
        $this->putJson('/api/relawan/profil', self::ISIAN)->assertForbidden();
    }

    public function test_tanpa_login_ditolak(): void
    {
        $this->getJson('/api/relawan/profil')->assertUnauthorized();
        $this->putJson('/api/relawan/profil', self::ISIAN)->assertUnauthorized();
    }

    public static function isianSalah(): array
    {
        return [
            'keahlian tidak dikenal' => [['keahlian' => ['memasak']], 'keahlian.0', 'Keahlian tidak dikenal.'],
            'keahlian kosong' => [['keahlian' => []], 'keahlian', 'Pilih minimal satu keahlian.'],
            'keahlian bukan daftar' => [['keahlian' => 'makanan'], 'keahlian', 'Keahlian harus berupa daftar.'],
            'kecamatan kosong' => [['kecamatan' => ''], 'kecamatan', 'Kecamatan wajib diisi.'],
            'kecamatan terlalu panjang' => [['kecamatan' => str_repeat('a', 51)], 'kecamatan', 'Kecamatan maksimal 50 karakter.'],
        ];
    }

    #[DataProvider('isianSalah')]
    public function test_isian_tidak_valid_ditolak(array $ubahan, string $kolom, string $pesan): void
    {
        $user = $this->relawanBaru();

        $response = $this->putJson('/api/relawan/profil', array_merge(self::ISIAN, $ubahan))->assertStatus(422);

        $this->assertSame($pesan, $response->json('errors')[$kolom][0]);
        $this->assertSame(0, ProfilRelawan::where('id_user', $user->id)->count());
    }
}
