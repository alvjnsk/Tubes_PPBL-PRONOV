<?php

namespace Tests\Feature;

use App\Models\User;
use App\Modules\Assistance\PenugasanRelawan;
use App\Modules\Assistance\PermintaanBantuan;
use Database\Seeders\DataUjiSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LacakStatusBantuanTest extends TestCase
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

    // warga1 mengirim, admin memverifikasi: relawan1 mendapat tawaran.
    private function tawaran(): PenugasanRelawan
    {
        $warga = $this->masuk('warga1');
        $this->postJson('/api/permintaan', $this->isian())->assertCreated();
        $id = PermintaanBantuan::where('id_user', $warga->id)->value('id_bantuan');

        $this->masuk('admin');
        $this->postJson("/api/permintaan/{$id}/verifikasi")->assertOk();

        return PenugasanRelawan::sole();
    }

    public function test_warga_tanpa_permintaan_mendapat_data_null(): void
    {
        $this->masuk('warga1');

        $this->getJson('/api/permintaan/saya')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data', null);
    }

    public function test_warga_hanya_melihat_permintaan_miliknya(): void
    {
        $milikWarga2 = PermintaanBantuan::where('id_user', User::where('email', 'warga2@floodsense.test')->value('id'))->sole();
        $milikWarga3 = PermintaanBantuan::where('id_user', User::where('email', 'warga3@floodsense.test')->value('id'))->sole();

        $this->masuk('warga2');
        $this->getJson('/api/permintaan/saya')
            ->assertOk()
            ->assertJsonPath('data.kode_permintaan', $milikWarga2->kode_permintaan)
            ->assertJsonPath('data.skor_prioritas', 77)
            ->assertJsonPath('data.kategori_bantuan', ['evakuasi'])
            ->assertJsonPath('data.relawan', null);

        $this->masuk('warga3');
        $this->getJson('/api/permintaan/saya')->assertJsonPath('data.kode_permintaan', $milikWarga3->kode_permintaan);

        // warga1 belum punya permintaan, jadi tidak melihat milik orang lain.
        $this->masuk('warga1');
        $this->getJson('/api/permintaan/saya')->assertJsonPath('data', null);
    }

    public function test_yang_ditampilkan_adalah_permintaan_terbaru(): void
    {
        $warga = $this->masuk('warga1');
        $lama = PermintaanBantuan::create([
            'id_user' => $warga->id, 'kode_permintaan' => 'FS-2611-0001', 'jumlah_orang' => 2,
            'kategori_bantuan' => 'makanan', 'latitude' => -6.9567, 'longitude' => 107.6935, 'kecamatan' => 'Gedebage',
            'skor_prioritas' => 30, 'tingkat_prioritas' => 'Sedang', 'status_bantuan' => 'Selesai',
            'dibuat_pada' => now()->subDays(20),
        ]);
        $baru = $this->postJson('/api/permintaan', $this->isian())->assertCreated()->json('data.kode_permintaan');

        $this->getJson('/api/permintaan/saya')
            ->assertJsonPath('data.kode_permintaan', $baru)
            ->assertJsonPath('data.status_bantuan', 'Menunggu Verifikasi');
        $this->assertNotSame($lama->kode_permintaan, $baru);
    }

    public function test_riwayat_urut_dan_benar_sampai_selesai_dengan_nama_relawan(): void
    {
        $tugas = $this->tawaran();
        $relawan = User::findOrFail($tugas->id_user);

        $this->masuk('relawan1');
        $this->travel(1)->minutes();
        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/terima")->assertOk();
        $this->travel(2)->minutes();
        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/berangkat")->assertOk();

        // Warga melihat linimasa sampai Dalam Perjalanan.
        $this->masuk('warga1');
        $respons = $this->getJson('/api/permintaan/saya')->assertOk();
        $respons->assertJsonPath('data.status_bantuan', 'Dalam Perjalanan')
            ->assertJsonPath('data.relawan.nama', $relawan->name)
            ->assertJsonPath('data.relawan.jarak_km', 2);
        $this->assertSame(
            ['Menunggu Verifikasi', 'Permintaan Diterima', 'Relawan Ditemukan', 'Dalam Perjalanan'],
            array_column($respons->json('data.riwayat'), 'status'),
        );
        $waktu = array_column($respons->json('data.riwayat'), 'waktu');
        $this->assertSame('2026-12-10T07:30:00+07:00', $waktu[0]);
        $this->assertSame('2026-12-10T07:33:00+07:00', $waktu[3]);
        $this->assertSame($waktu, collect($waktu)->sort()->values()->all());

        // Setelah selesai, nama relawan tetap tampil.
        $this->masuk('relawan1');
        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/selesai")->assertOk();
        $this->masuk('warga1');
        $this->getJson('/api/permintaan/saya')
            ->assertJsonPath('data.status_bantuan', 'Selesai')
            ->assertJsonPath('data.relawan.nama', $relawan->name)
            ->assertJsonCount(5, 'data.riwayat');
    }

    public function test_relawan_belum_menerima_tidak_ditampilkan_dan_data_pribadi_tidak_bocor(): void
    {
        $tugas = $this->tawaran();
        $relawan = User::findOrFail($tugas->id_user);
        $this->masuk('warga1');

        // Masih Menunggu Respons: belum ada relawan yang ditampilkan.
        $this->getJson('/api/permintaan/saya')->assertJsonPath('data.relawan', null);

        $this->masuk('relawan1');
        $this->postJson("/api/penugasan/{$tugas->id_penugasan}/terima")->assertOk();
        $this->masuk('warga1');
        $isi = $this->getJson('/api/permintaan/saya')->assertJsonPath('data.relawan.nama', $relawan->name)->getContent();

        $this->assertStringNotContainsString($relawan->phone, $isi);
        $this->assertStringNotContainsString($relawan->email, $isi);
        $this->assertSame(['nama', 'jarak_km'], array_keys(json_decode($isi, true)['data']['relawan']));
    }

    public function test_alasan_penolakan_admin_tampil_di_riwayat(): void
    {
        $this->masuk('warga1');
        $this->postJson('/api/permintaan', $this->isian())->assertCreated();
        $id = PermintaanBantuan::where('id_user', User::where('email', 'warga1@floodsense.test')->value('id'))->value('id_bantuan');
        $this->masuk('admin');
        $this->postJson("/api/permintaan/{$id}/tolak", ['alasan' => 'Lokasi tidak sesuai'])->assertOk();

        $this->masuk('warga1');
        $respons = $this->getJson('/api/permintaan/saya')->assertJsonPath('data.status_bantuan', 'Ditolak');
        $this->assertSame('Lokasi tidak sesuai', $respons->json('data.riwayat.1.catatan'));
        $this->assertNull($respons->json('data.riwayat.0.catatan'));
    }

    public function test_hanya_warga_yang_boleh(): void
    {
        $this->masuk('relawan1');
        $this->getJson('/api/permintaan/saya')->assertForbidden();
        $this->masuk('admin');
        $this->getJson('/api/permintaan/saya')->assertForbidden();
    }

    public function test_tanpa_token_ditolak_401(): void
    {
        $this->getJson('/api/permintaan/saya')->assertUnauthorized()->assertJsonPath('success', false);
    }
}
