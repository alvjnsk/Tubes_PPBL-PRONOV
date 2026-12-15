<?php

namespace Tests\Feature;

use App\Models\User;
use App\Modules\Assistance\PermintaanBantuan;
use Database\Seeders\DataUjiSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class VerifikasiPermintaanTest extends TestCase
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

    // Warga1 mengirim; hasilnya satu permintaan berstatus Menunggu Verifikasi.
    private function kirimSebagaiWarga1(): PermintaanBantuan
    {
        $warga = $this->masuk('warga1');
        $this->postJson('/api/permintaan', $this->isian())->assertCreated();

        return PermintaanBantuan::where('id_user', $warga->id)->sole();
    }

    public function test_antrean_hanya_menunggu_verifikasi_diurut_skor_tertinggi(): void
    {
        // Data uji sudah "Permintaan Diterima", jadi tidak masuk antrean.
        $p1 = $this->kirimSebagaiWarga1();

        $warga3 = User::where('email', 'warga3@floodsense.test')->sole();
        PermintaanBantuan::where('id_user', $warga3->id)->update(['status_bantuan' => 'Menunggu Verifikasi']);

        $this->masuk('admin');
        $this->getJson('/api/permintaan/antrean')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.kode_permintaan', $p1->kode_permintaan)
            ->assertJsonPath('data.0.skor_prioritas', 77)
            ->assertJsonPath('data.0.warga.name', 'Nayla Putri')
            ->assertJsonPath('data.1.skor_prioritas', 54)
            ->assertJsonPath('meta.total', 2);
    }

    public function test_verifikasi_mengubah_status_dan_mencatat_admin(): void
    {
        $p = $this->kirimSebagaiWarga1();
        $admin = $this->masuk('admin');

        $this->postJson("/api/permintaan/{$p->id_bantuan}/verifikasi")
            ->assertOk()
            ->assertJsonPath('data.status_bantuan', 'Permintaan Diterima');

        $this->assertSame('Permintaan Diterima', $p->fresh()->status_bantuan);
        $riwayat = $p->riwayat()->latest('id_riwayat')->first();
        $this->assertSame([$admin->id, 'Permintaan Diterima', null], [$riwayat->id_user, $riwayat->status, $riwayat->catatan]);
        $this->assertSame(2, $p->riwayat()->count());

        // Antrean kosong lagi.
        $this->getJson('/api/permintaan/antrean')->assertJsonCount(0, 'data');
    }

    public function test_tolak_mencatat_alasan_dan_membebaskan_warga(): void
    {
        $p = $this->kirimSebagaiWarga1();
        $admin = $this->masuk('admin');

        $this->postJson("/api/permintaan/{$p->id_bantuan}/tolak", ['alasan' => 'Lokasi tidak sesuai'])
            ->assertOk()
            ->assertJsonPath('data.status_bantuan', 'Ditolak');

        $riwayat = $p->riwayat()->latest('id_riwayat')->first();
        $this->assertSame([$admin->id, 'Ditolak', 'Lokasi tidak sesuai'], [$riwayat->id_user, $riwayat->status, $riwayat->catatan]);

        // Permintaan Ditolak tidak dihitung aktif: warga boleh kirim lagi.
        $this->masuk('warga1');
        $this->postJson('/api/permintaan', $this->isian())->assertCreated();
    }

    public function test_menunggu_verifikasi_dihitung_aktif(): void
    {
        $this->kirimSebagaiWarga1();

        $this->postJson('/api/permintaan', $this->isian())->assertConflict();
    }

    public function test_tidak_bisa_memproses_dua_kali_atau_yang_bukan_menunggu(): void
    {
        $p = $this->kirimSebagaiWarga1();
        $this->masuk('admin');
        $this->postJson("/api/permintaan/{$p->id_bantuan}/verifikasi")->assertOk();

        $this->postJson("/api/permintaan/{$p->id_bantuan}/verifikasi")
            ->assertUnprocessable()
            ->assertJsonPath('success', false)
            ->assertJsonPath('data.status_bantuan', 'Permintaan Diterima');
        $this->postJson("/api/permintaan/{$p->id_bantuan}/tolak")->assertUnprocessable();

        $this->assertSame(2, $p->riwayat()->count());
    }

    public function test_id_tidak_ada_404_dan_alasan_terlalu_panjang_422(): void
    {
        $this->masuk('admin');

        $this->postJson('/api/permintaan/99999/verifikasi')->assertNotFound()->assertJsonPath('success', false);
        $this->postJson('/api/permintaan/99999/tolak', ['alasan' => str_repeat('a', 501)])
            ->assertUnprocessable()->assertJsonValidationErrors('alasan');
    }

    public function test_hanya_admin_yang_boleh(): void
    {
        $p = $this->kirimSebagaiWarga1();

        $this->getJson('/api/permintaan/antrean')->assertForbidden();
        $this->postJson("/api/permintaan/{$p->id_bantuan}/verifikasi")->assertForbidden();
        $this->postJson("/api/permintaan/{$p->id_bantuan}/tolak")->assertForbidden();

        $this->masuk('relawan1');
        $this->getJson('/api/permintaan/antrean')->assertForbidden();

        $this->assertSame('Menunggu Verifikasi', $p->fresh()->status_bantuan);
    }
}
