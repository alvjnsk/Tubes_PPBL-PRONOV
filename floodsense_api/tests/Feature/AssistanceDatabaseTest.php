<?php

namespace Tests\Feature;

use App\Models\User;
use App\Modules\Assistance\PermintaanBantuan;
use App\Modules\Assistance\ProfilRelawan;
use App\Modules\Assistance\SawService;
use App\Modules\Assistance\Sensor;
use Database\Seeders\DatabaseSeeder;
use Database\Seeders\DataUjiSeeder;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AssistanceDatabaseTest extends TestCase
{
    use RefreshDatabase;

    public function test_data_uji_sesuai_dokumen_dan_aman_dijalankan_dua_kali(): void
    {
        $this->seed(DataUjiSeeder::class);
        $this->seed(DataUjiSeeder::class);

        $this->assertSame(5, Sensor::count());
        $this->assertSame(10, ProfilRelawan::count());
        $this->assertSame(16, User::count());
        $this->assertSame(
            [[77.0, 'Darurat'], [54.0, 'Tinggi'], [29.0, 'Sedang']],
            PermintaanBantuan::orderByDesc('skor_prioritas')->get()
                ->map(fn ($p) => [$p->skor_prioritas, $p->tingkat_prioritas])->all()
        );

        $permintaan = PermintaanBantuan::first();
        $this->assertSame('warga2@floodsense.test', $permintaan->user->email);
        $this->assertCount(1, $permintaan->riwayat);
    }

    public function test_skor_data_uji_sama_dengan_saw_service(): void
    {
        $this->freezeSecond();
        $this->seed(DataUjiSeeder::class);

        $gedebage = Sensor::where('nama_lokasi', 'like', 'SNS-GDB-01%')->sole();
        $this->assertSame(85.0, $gedebage->riwayat()->sole()->ketinggian_air);

        foreach (PermintaanBantuan::all() as $p) {
            $hasil = (new SawService)->hitung(
                $p->jumlah_orang, $p->kondisi_rentan, $p->kategori_bantuan,
                $p->ketinggian_air, (int) $p->dibuat_pada->diffInMinutes(now()),
            );
            $this->assertSame([$p->skor_prioritas, $p->tingkat_prioritas], [$hasil['skor'], $hasil['tingkat']]);
        }
    }

    public function test_admin_dibuat_hanya_jika_env_diisi(): void
    {
        config(['floodsense.seed_admin_email' => null, 'floodsense.seed_admin_password' => null]);
        $this->seed(DatabaseSeeder::class);
        $this->assertSame(0, User::count());

        config(['floodsense.seed_admin_email' => 'admin@example.com', 'floodsense.seed_admin_password' => 'Contoh1234']);
        $this->seed(DatabaseSeeder::class);
        $this->assertSame('admin', User::sole()->role);
    }

    public function test_warga_dengan_permintaan_tidak_bisa_dihapus(): void
    {
        $this->seed(DataUjiSeeder::class);

        $this->expectException(QueryException::class);
        User::where('email', 'warga2@floodsense.test')->sole()->delete();
    }
}
