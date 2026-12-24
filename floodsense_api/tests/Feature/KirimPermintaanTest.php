<?php

namespace Tests\Feature;

use App\Models\User;
use App\Modules\Assistance\PermintaanBantuan;
use App\Modules\Assistance\RiwayatStatus;
use Database\Seeders\DataUjiSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class KirimPermintaanTest extends TestCase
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

    // Isian sesuai vektor 1.
    private function isian(array $ganti = []): array
    {
        return array_merge([
            'jumlah_orang' => 5,
            'kategori_bantuan' => ['evakuasi'],
            'kondisi_rentan' => ['lansia', 'anak'],
            'latitude' => -6.9567,
            'longitude' => 107.6935,
            'kecamatan' => 'Gedebage',
            'kelurahan' => 'Rancabolang',
            'deskripsi' => 'Air masuk rumah setinggi pinggang',
        ], $ganti);
    }

    public function test_bb03_kirim_permintaan_lengkap(): void
    {
        $warga = $this->masuk('warga1');

        $this->postJson('/api/permintaan', $this->isian())
            ->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.kode_permintaan', 'FS-2612-0004')
            ->assertJsonPath('data.status_bantuan', 'Menunggu Verifikasi')
            ->assertJsonPath('data.skor_prioritas', 77)
            ->assertJsonPath('data.tingkat_prioritas', 'Darurat')
            ->assertJsonPath('data.ketinggian_air', 85)
            ->assertJsonPath('data.sensor', 'SNS-GDB-01 Gedebage (simulasi)')
            ->assertJsonPath('data.rincian_skor', ['C1' => 9, 'C2' => 25, 'C3' => 20, 'C4' => 20, 'C5' => 3]);

        $p = PermintaanBantuan::where('id_user', $warga->id)->sole();
        $this->assertSame('lansia,anak', $p->kondisi_rentan);
        $this->assertSame('2026-12-10T07:30:00+07:00', $p->dibuat_pada->toIso8601String());

        $riwayat = RiwayatStatus::where('id_bantuan', $p->id_bantuan)->sole();
        $this->assertSame('Menunggu Verifikasi', $riwayat->status);
        $this->assertNull($riwayat->id_user);
    }

    public function test_bb04_tanpa_kategori_ditolak(): void
    {
        $this->masuk('warga1');

        $this->postJson('/api/permintaan', $this->isian(['kategori_bantuan' => []]))
            ->assertUnprocessable()
            ->assertJsonPath('success', false)
            ->assertJsonPath('errors.kategori_bantuan.0', 'Pilih minimal satu kategori bantuan.');

        $this->assertSame(3, PermintaanBantuan::count());
    }

    public function test_bb04_isian_salah_dan_lokasi_luar_bandung_ditolak(): void
    {
        $this->masuk('warga1');

        $this->postJson('/api/permintaan', $this->isian([
            'jumlah_orang' => 0, 'latitude' => -7.2, 'longitude' => 107.9, 'kecamatan' => '',
        ]))
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['jumlah_orang', 'latitude', 'longitude', 'kecamatan']);

        $this->assertSame(3, PermintaanBantuan::count());
    }

    public function test_bb05_permintaan_ganda_ditolak(): void
    {
        $warga = $this->masuk('warga2');
        $kode = PermintaanBantuan::where('id_user', $warga->id)->value('kode_permintaan');

        $this->postJson('/api/permintaan', $this->isian())
            ->assertConflict()
            ->assertJsonPath('success', false)
            ->assertJsonPath('data.kode_permintaan', $kode);

        $this->assertSame(3, PermintaanBantuan::count());
    }

    public function test_boleh_kirim_lagi_setelah_selesai_dan_nomor_mulai_ulang_tiap_bulan(): void
    {
        $this->masuk('warga2');
        PermintaanBantuan::query()->update(['status_bantuan' => 'Selesai']);
        // Pukul 00.30 WIB tanggal 1 masih 31 Desember menurut UTC.
        $this->travelTo('2027-01-01 00:30:00');

        $this->postJson('/api/permintaan', $this->isian())
            ->assertCreated()
            ->assertJsonPath('data.kode_permintaan', 'FS-2701-0001');
    }

    public function test_tanpa_pembacaan_sensor_baru_c4_nol(): void
    {
        $this->masuk('warga1');
        $this->travel(16)->minutes();

        $this->postJson('/api/permintaan', $this->isian(['kategori_bantuan' => ['makanan', 'evakuasi']]))
            ->assertCreated()
            ->assertJsonPath('data.ketinggian_air', null)
            ->assertJsonPath('data.sensor', null)
            ->assertJsonPath('data.rincian_skor.C4', 0)
            ->assertJsonPath('data.skor_prioritas', 57);

        // Kebutuhan utama disimpan di urutan pertama.
        $this->assertSame('evakuasi,makanan', PermintaanBantuan::latest('id_bantuan')->value('kategori_bantuan'));
    }

    public function test_hanya_warga_yang_boleh_mengirim(): void
    {
        $this->postJson('/api/permintaan', $this->isian())->assertUnauthorized()->assertJsonPath('success', false);

        $this->masuk('relawan1');
        $this->postJson('/api/permintaan', $this->isian())->assertForbidden();
    }
}
