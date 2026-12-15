<?php

namespace Tests\Feature;

use App\Models\User;
use App\Modules\Assistance\MatchingService;
use App\Modules\Assistance\PenugasanRelawan;
use App\Modules\Assistance\PermintaanBantuan;
use App\Modules\Assistance\ProfilRelawan;
use Database\Seeders\DataUjiSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Mockery\MockInterface;
use PHPUnit\Framework\Attributes\DataProvider;
use RuntimeException;
use Tests\TestCase;

class PenugasanRelawanTest extends TestCase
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

    private function isian(): array
    {
        return [
            'jumlah_orang' => 5, 'kategori_bantuan' => ['evakuasi'], 'kondisi_rentan' => ['lansia', 'anak'],
            'latitude' => -6.9567, 'longitude' => 107.6935, 'kecamatan' => 'Gedebage',
        ];
    }

    // warga1 mengirim, admin memverifikasi: relawan1 (evakuasi, sekitar 2 km) mendapat tawaran.
    private function tawaran(): PenugasanRelawan
    {
        $warga = $this->masuk('warga1');
        $this->postJson('/api/permintaan', $this->isian())->assertCreated();
        $id = PermintaanBantuan::where('id_user', $warga->id)->value('id_bantuan');

        $this->masuk('admin');
        $this->postJson("/api/permintaan/{$id}/verifikasi")->assertOk();

        return PenugasanRelawan::sole();
    }

    private function riwayatTerakhir(PermintaanBantuan $p)
    {
        return $p->riwayat()->latest('id_riwayat')->first();
    }

    public function test_alur_lengkap_terima_berangkat_selesai(): void
    {
        $tugas = $this->tawaran();
        $relawan = $this->masuk('relawan1');
        $permintaan = $tugas->permintaan;

        $this->getJson('/api/penugasan')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id_penugasan', $tugas->id_penugasan)
            ->assertJsonPath('data.0.status_penugasan', 'Menunggu Respons')
            ->assertJsonPath('data.0.permintaan.kode_permintaan', $permintaan->kode_permintaan)
            ->assertJsonPath('data.0.permintaan.kategori_bantuan', ['evakuasi'])
            ->assertJsonPath('data.0.permintaan.skor_prioritas', 77)
            ->assertJsonPath('data.0.permintaan.kecamatan', 'Gedebage')
            ->assertJsonPath('data.0.permintaan.latitude', -6.9567);

        // Terima
        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/terima")
            ->assertOk()
            ->assertJsonPath('data.status_penugasan', 'Diterima')
            ->assertJsonPath('data.status_bantuan', 'Relawan Ditemukan');
        $this->assertNotNull($tugas->fresh()->waktu_respon);
        $this->assertSame('Bertugas', ProfilRelawan::where('id_user', $relawan->id)->value('status_ketersediaan'));
        $riwayat = $this->riwayatTerakhir($permintaan);
        $this->assertSame([$relawan->id, 'Relawan Ditemukan'], [$riwayat->id_user, $riwayat->status]);

        // Tugas aktif tetap tampil, kini berstatus Diterima.
        $this->getJson('/api/penugasan')->assertJsonPath('data.0.status_penugasan', 'Diterima');

        // Berangkat
        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/berangkat")
            ->assertOk()
            ->assertJsonPath('data.status_bantuan', 'Dalam Perjalanan');
        $this->assertSame('Dalam Perjalanan', $permintaan->fresh()->status_bantuan);
        $this->assertSame('Dalam Perjalanan', $this->riwayatTerakhir($permintaan)->status);
        $this->assertSame('Bertugas', ProfilRelawan::where('id_user', $relawan->id)->value('status_ketersediaan'));

        // Selesai
        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/selesai")
            ->assertOk()
            ->assertJsonPath('data.status_penugasan', 'Selesai')
            ->assertJsonPath('data.status_bantuan', 'Selesai');
        $this->assertNotNull($tugas->fresh()->waktu_selesai);
        $this->assertSame('Selesai', $permintaan->fresh()->status_bantuan);
        $riwayat = $this->riwayatTerakhir($permintaan);
        $this->assertSame([$relawan->id, 'Selesai'], [$riwayat->id_user, $riwayat->status]);
        $this->assertSame('Tersedia', ProfilRelawan::where('id_user', $relawan->id)->value('status_ketersediaan'));
        $this->assertSame(
            ['Menunggu Verifikasi', 'Permintaan Diterima', 'Relawan Ditemukan', 'Dalam Perjalanan', 'Selesai'],
            $permintaan->riwayat()->orderBy('id_riwayat')->pluck('status')->all(),
        );
        $this->getJson('/api/penugasan')->assertJsonCount(0, 'data');

        // Setelah Selesai warga boleh mengirim permintaan baru.
        $this->masuk('warga1');
        $this->postJson('/api/permintaan', $this->isian())->assertCreated();
    }

    public function test_tolak_lalu_relawan_berikutnya_ditawari(): void
    {
        $tugas = $this->tawaran();
        $relawan1 = $this->masuk('relawan1');

        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/tolak")
            ->assertOk()
            ->assertJsonPath('data.status_penugasan', 'Ditolak')
            ->assertJsonPath('data.status_bantuan', 'Permintaan Diterima');

        $this->assertNotNull($tugas->fresh()->waktu_respon);
        $this->assertSame('Tersedia', ProfilRelawan::where('id_user', $relawan1->id)->value('status_ketersediaan'));
        $this->assertSame('Permintaan Diterima', $tugas->permintaan->fresh()->status_bantuan);
        $this->getJson('/api/penugasan')->assertJsonCount(0, 'data');

        // relawan4 (penyelamatan, evakuasi) adalah kandidat terbaik berikutnya.
        $relawan4 = User::where('email', 'relawan4@floodsense.test')->sole();
        $baru = PenugasanRelawan::where('status_penugasan', 'Menunggu Respons')->sole();
        $this->assertSame([$tugas->id_bantuan, $relawan4->id], [$baru->id_bantuan, $baru->id_user]);

        $this->masuk('relawan4');
        $this->getJson('/api/penugasan')->assertJsonCount(1, 'data')->assertJsonPath('data.0.id_penugasan', $baru->id_penugasan);
    }

    public function test_tolak_tanpa_kandidat_lain_tetap_berhasil(): void
    {
        $tugas = $this->tawaran();
        ProfilRelawan::where('id_user', '!=', $tugas->id_user)->update(['status_ketersediaan' => 'Tidak Tersedia']);
        $this->masuk('relawan1');

        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/tolak")->assertOk();

        $this->assertSame('Ditolak', $tugas->fresh()->status_penugasan);
        $this->assertSame(1, PenugasanRelawan::count());
    }

    public function test_kegagalan_matching_tidak_membatalkan_penolakan(): void
    {
        $tugas = $this->tawaran();
        $this->mock(MatchingService::class, fn (MockInterface $m) => $m->shouldReceive('tawarkan')->once()->andThrow(new RuntimeException('gagal')));
        $this->masuk('relawan1');

        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/tolak")->assertOk();

        $this->assertSame('Ditolak', $tugas->fresh()->status_penugasan);
        $this->assertNotNull($tugas->fresh()->waktu_respon);
    }

    public static function aksi(): array
    {
        return ['terima' => ['terima'], 'tolak' => ['tolak'], 'berangkat' => ['berangkat'], 'selesai' => ['selesai']];
    }

    #[DataProvider('aksi')]
    public function test_relawan_lain_tidak_boleh_mengakses_penugasan_orang(string $aksi): void
    {
        $tugas = $this->tawaran();
        $this->masuk('relawan2');

        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/{$aksi}")
            ->assertForbidden()
            ->assertJsonPath('success', false);

        $this->assertSame('Menunggu Respons', $tugas->fresh()->status_penugasan);
        $this->assertNull($tugas->fresh()->waktu_respon);
        $this->assertSame('Permintaan Diterima', $tugas->permintaan->fresh()->status_bantuan);
    }

    public function test_daftar_hanya_berisi_penugasan_milik_sendiri(): void
    {
        $this->tawaran();
        $this->masuk('relawan2');

        $this->getJson('/api/penugasan')->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_status_tidak_sesuai_ditolak_409(): void
    {
        $tugas = $this->tawaran();
        $url = fn (string $aksi) => "/api/penugasan/{$tugas->id_penugasan}/{$aksi}";
        $this->masuk('relawan1');

        // Masih Menunggu Respons: belum bisa berangkat atau selesai.
        $this->postJson($url('berangkat'))->assertConflict()->assertJsonPath('data.status_penugasan', 'Menunggu Respons');
        $this->postJson($url('selesai'))->assertConflict();

        $this->postJson($url('terima'))->assertOk();
        // Sudah Diterima: tidak bisa diterima atau ditolak lagi, dan tidak bisa langsung selesai.
        $this->postJson($url('terima'))->assertConflict();
        $this->postJson($url('tolak'))->assertConflict()->assertJsonPath('data.status_penugasan', 'Diterima');
        $this->postJson($url('selesai'))->assertConflict()->assertJsonPath('data.status_bantuan', 'Relawan Ditemukan');

        $this->postJson($url('berangkat'))->assertOk();
        $this->postJson($url('berangkat'))->assertConflict();

        $this->postJson($url('selesai'))->assertOk();
        foreach (['terima', 'tolak', 'berangkat', 'selesai'] as $aksi) {
            $this->postJson($url($aksi))->assertConflict()->assertJsonPath('data.status_penugasan', 'Selesai');
        }

        // Tidak ada baris riwayat tambahan dari permintaan yang ditolak.
        $this->assertSame(5, $tugas->permintaan->riwayat()->count());
    }

    public function test_penugasan_yang_sudah_ditolak_tidak_bisa_diterima(): void
    {
        $tugas = $this->tawaran();
        $this->masuk('relawan1');
        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/tolak")->assertOk();

        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/terima")->assertConflict();
        $this->assertSame('Tersedia', ProfilRelawan::where('id_user', $tugas->id_user)->value('status_ketersediaan'));
    }

    public function test_id_tidak_ada_404(): void
    {
        $this->masuk('relawan1');

        foreach (['terima', 'tolak', 'berangkat', 'selesai'] as $aksi) {
            $this->postJson("/api/penugasan/99999/{$aksi}")->assertNotFound()->assertJsonPath('success', false);
        }
    }

    public function test_warga_dan_admin_tidak_boleh_mengakses(): void
    {
        $tugas = $this->tawaran();

        foreach (['warga1', 'admin'] as $akun) {
            $this->masuk($akun);
            $this->getJson('/api/penugasan')->assertForbidden();
            foreach (['terima', 'tolak', 'berangkat', 'selesai'] as $aksi) {
                $this->postJson("/api/penugasan/{$tugas->id_penugasan}/{$aksi}")->assertForbidden();
            }
        }

        $this->assertSame('Menunggu Respons', $tugas->fresh()->status_penugasan);
    }

    public function test_tanpa_token_ditolak_401(): void
    {
        $this->getJson('/api/penugasan')->assertUnauthorized()->assertJsonPath('success', false);
        $this->postJson('/api/penugasan/1/terima')->assertUnauthorized();
    }
}
