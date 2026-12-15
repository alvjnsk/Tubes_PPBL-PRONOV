<?php

namespace Tests\Feature;

use App\Models\User;
use App\Modules\Assistance\MatchingService;
use App\Modules\Assistance\PenugasanRelawan;
use App\Modules\Assistance\PermintaanBantuan;
use App\Modules\Assistance\ProfilRelawan;
use Database\Seeders\DataUjiSeeder;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Mockery\MockInterface;
use RuntimeException;
use Tests\TestCase;

class ProsesPenugasanTest extends TestCase
{
    use RefreshDatabase;

    private int $urut = 0;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-10 07:30:00');
        $this->seed(DataUjiSeeder::class);
        // Permintaan contoh dari seeder dihapus agar setiap test memakai datanya sendiri.
        PermintaanBantuan::query()->delete();
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();
        parent::tearDown();
    }

    private function relawan(int $no): User
    {
        return User::where('email', "relawan{$no}@floodsense.test")->sole();
    }

    // Lokasi Gedebage; default: vektor 1 (77, Darurat).
    private function permintaan(array $ganti = []): PermintaanBantuan
    {
        $this->urut++;

        return PermintaanBantuan::create(array_merge([
            'id_user' => User::where('email', "warga{$this->urut}@floodsense.test")->value('id'),
            'kode_permintaan' => sprintf('FS-2612-%04d', $this->urut),
            'jumlah_orang' => 5,
            'kondisi_rentan' => 'lansia,anak',
            'kategori_bantuan' => 'evakuasi',
            'latitude' => -6.9567,
            'longitude' => 107.6935,
            'kecamatan' => 'Gedebage',
            'ketinggian_air' => 85,
            'skor_prioritas' => 77,
            'tingkat_prioritas' => 'Darurat',
            'status_bantuan' => PermintaanBantuan::DITERIMA,
            'dibuat_pada' => now(),
        ], $ganti));
    }

    private function tawaran(PermintaanBantuan $p, User $relawan, int $menitLalu, string $status = PenugasanRelawan::MENUNGGU): PenugasanRelawan
    {
        return PenugasanRelawan::create([
            'id_bantuan' => $p->id_bantuan,
            'id_user' => $relawan->id,
            'jarak_km' => 2,
            'skor_kecocokan' => 80,
            'status_penugasan' => $status,
            'waktu_ditugaskan' => now()->subMinutes($menitLalu),
        ]);
    }

    private function aktif(PermintaanBantuan $p)
    {
        return PenugasanRelawan::where('id_bantuan', $p->id_bantuan)
            ->whereIn('status_penugasan', [PenugasanRelawan::MENUNGGU, PenugasanRelawan::DITERIMA])
            ->get();
    }

    public function test_tawaran_melewati_batas_kedaluwarsa_dan_relawan_berikutnya_ditawari(): void
    {
        $lewat = $this->tawaran($a = $this->permintaan(), $this->relawan(1), 6);
        $tepat = $this->tawaran($b = $this->permintaan(), $this->relawan(4), 5);
        $baru = $this->tawaran($c = $this->permintaan(), $this->relawan(9), 4);

        $this->artisan('floodsense:proses-penugasan')
            ->expectsOutputToContain('Tawaran kedaluwarsa: 2')
            ->expectsOutputToContain('Tawaran baru: 2')
            ->assertSuccessful();

        $this->assertSame('Kedaluwarsa', $lewat->fresh()->status_penugasan);
        $this->assertSame('Kedaluwarsa', $tepat->fresh()->status_penugasan);
        $this->assertNull($lewat->fresh()->waktu_respon);
        $this->assertSame('Menunggu Respons', $baru->fresh()->status_penugasan);

        // A dan B ditawarkan lagi ke relawan lain yang memenuhi syarat (evakuasi, Tersedia, ≤ 5 km).
        // relawan9 masih memegang tawaran C, jadi tidak dipilih.
        foreach ([[$a, 1], [$b, 4]] as [$p, $lama]) {
            $aktif = $this->aktif($p)->sole();
            $this->assertNotContains($aktif->id_user, [$this->relawan($lama)->id, $this->relawan(9)->id]);
        }
        $this->assertSame(PermintaanBantuan::DITERIMA, $a->fresh()->status_bantuan);
    }

    public function test_batas_waktu_dibaca_dari_config(): void
    {
        config(['floodsense.tawaran_batas_menit' => 10]);
        $t = $this->tawaran($this->permintaan(), $this->relawan(1), 6);

        $this->artisan('floodsense:proses-penugasan')->expectsOutputToContain('Tawaran kedaluwarsa: 0');

        $this->assertSame('Menunggu Respons', $t->fresh()->status_penugasan);
    }

    public function test_permintaan_tanpa_penugasan_aktif_mendapat_tawaran_ke_relawan_berikutnya(): void
    {
        // relawan1 sudah menolak; relawan berikutnya yang terbaik adalah relawan4.
        $p = $this->permintaan();
        $this->tawaran($p, $this->relawan(1), 2, PenugasanRelawan::DITOLAK);
        // Belum diverifikasi: tidak dicarikan relawan.
        $menunggu = $this->permintaan(['status_bantuan' => PermintaanBantuan::MENUNGGU]);

        $this->artisan('floodsense:proses-penugasan')->expectsOutputToContain('Tawaran baru: 1');

        $this->assertSame($this->relawan(4)->id, $this->aktif($p)->sole()->id_user);
        $this->assertSame(0, PenugasanRelawan::where('id_bantuan', $menunggu->id_bantuan)->count());
    }

    public function test_permintaan_dengan_penugasan_aktif_tidak_ditawari_ganda(): void
    {
        $menunggu = $this->permintaan();
        $this->tawaran($menunggu, $this->relawan(1), 2);
        $diterima = $this->permintaan(['status_bantuan' => PermintaanBantuan::RELAWAN_DITEMUKAN]);
        $this->tawaran($diterima, $this->relawan(4), 30, PenugasanRelawan::DITERIMA);
        $kosong = $this->permintaan();

        $this->artisan('floodsense:proses-penugasan')->expectsOutputToContain('Tawaran baru: 1');
        // Dijalankan lagi: tidak ada tawaran tambahan.
        $this->artisan('floodsense:proses-penugasan')->expectsOutputToContain('Tawaran baru: 0');

        $this->assertCount(1, $this->aktif($menunggu));
        $this->assertCount(1, $this->aktif($diterima));
        $this->assertCount(1, $this->aktif($kosong));
        $this->assertSame(3, PenugasanRelawan::count());
    }

    public function test_tawarkan_langsung_juga_tidak_membuat_tawaran_ganda(): void
    {
        $p = $this->permintaan();
        $matching = app(MatchingService::class);

        $this->assertNotNull($matching->tawarkan($p));
        $this->assertNull($matching->tawarkan($p));
        $this->assertSame(1, PenugasanRelawan::count());
    }

    public function test_skor_naik_saat_waktu_tunggu_bertambah_sedang_menjadi_tinggi(): void
    {
        // 1 orang (3) + lansia (15) + air bersih (10) + air 40 cm (12) + tunggu < 15 menit (3) = 43, Sedang.
        $p = $this->permintaan([
            'jumlah_orang' => 1, 'kondisi_rentan' => 'lansia', 'kategori_bantuan' => 'air_bersih',
            'ketinggian_air' => 40, 'skor_prioritas' => 43, 'tingkat_prioritas' => 'Sedang',
        ]);
        // Tidak ada relawan agar test ini hanya tentang skor.
        ProfilRelawan::query()->update(['status_ketersediaan' => 'Tidak Tersedia']);

        Carbon::setTestNow(now()->addMinutes(14));
        $this->artisan('floodsense:proses-penugasan')->expectsOutputToContain('Skor diperbarui: 0');
        $this->assertSame([43.0, 'Sedang'], [$p->fresh()->skor_prioritas, $p->fresh()->tingkat_prioritas]);

        // 15 menit: C5 naik dari 3 ke 6, jadi 46, Tinggi.
        Carbon::setTestNow(now()->addMinute());
        $this->artisan('floodsense:proses-penugasan')->expectsOutputToContain('Skor diperbarui: 1');
        $this->assertSame([46.0, 'Tinggi'], [$p->fresh()->skor_prioritas, $p->fresh()->tingkat_prioritas]);

        // Lebih dari 2 jam: C5 = 15, jadi 55.
        Carbon::setTestNow(now()->addMinutes(110));
        $this->artisan('floodsense:proses-penugasan');
        $this->assertSame(55.0, $p->fresh()->skor_prioritas);
        $this->assertSame(PermintaanBantuan::DITERIMA, $p->fresh()->status_bantuan);
    }

    public function test_selesai_dan_ditolak_tidak_dihitung_ulang(): void
    {
        // Skor 10 sengaja salah; jika dihitung ulang akan berubah.
        $lama = ['dibuat_pada' => now()->subHours(3), 'skor_prioritas' => 10, 'tingkat_prioritas' => 'Sedang'];
        $selesai = $this->permintaan($lama + ['status_bantuan' => PermintaanBantuan::SELESAI]);
        $ditolak = $this->permintaan($lama + ['status_bantuan' => PermintaanBantuan::DITOLAK]);
        $jalan = $this->permintaan($lama + ['status_bantuan' => PermintaanBantuan::DALAM_PERJALANAN]);

        $this->artisan('floodsense:proses-penugasan')->expectsOutputToContain('Skor diperbarui: 1');

        $this->assertSame([10.0, 'Sedang'], [$selesai->fresh()->skor_prioritas, $selesai->fresh()->tingkat_prioritas]);
        $this->assertSame([10.0, 'Sedang'], [$ditolak->fresh()->skor_prioritas, $ditolak->fresh()->tingkat_prioritas]);
        // Belum Selesai: dihitung ulang (77 - 3 + 15 = 89), statusnya tetap.
        $this->assertSame([89.0, 'Darurat'], [$jalan->fresh()->skor_prioritas, $jalan->fresh()->tingkat_prioritas]);
        $this->assertSame(PermintaanBantuan::DALAM_PERJALANAN, $jalan->fresh()->status_bantuan);
    }

    public function test_satu_permintaan_gagal_tidak_menghentikan_yang_lain(): void
    {
        $this->permintaan(['skor_prioritas' => 90]);
        $kedua = $this->permintaan(['skor_prioritas' => 50, 'dibuat_pada' => now()->subMinutes(20)]);
        $this->mock(MatchingService::class, fn (MockInterface $m) => $m->shouldReceive('tawarkan')->twice()
            ->andReturnUsing(fn (PermintaanBantuan $p) => $p->skor_prioritas >= 90
                ? throw new RuntimeException('gagal')
                : null));

        $this->artisan('floodsense:proses-penugasan')
            ->expectsOutputToContain('Tawaran baru: 0')
            ->assertSuccessful();

        // Langkah hitung ulang skor tetap berjalan setelah kegagalan matching.
        $this->assertSame(80.0, $kedua->fresh()->skor_prioritas);
    }

    public function test_command_terjadwal_tiap_5_menit_tanpa_tumpang_tindih(): void
    {
        $this->app->make(Kernel::class)->bootstrap();

        $event = collect($this->app->make(Schedule::class)->events())
            ->filter(fn ($e) => str_contains((string) $e->command, 'floodsense:proses-penugasan'))
            ->sole();

        $this->assertSame('*/5 * * * *', $event->expression);
        $this->assertTrue($event->withoutOverlapping);
    }
}
