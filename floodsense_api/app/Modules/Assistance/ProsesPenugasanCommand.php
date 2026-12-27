<?php

namespace App\Modules\Assistance;

use Illuminate\Console\Command;

/** Dijadwalkan tiap 5 menit di routes/console.php. */
class ProsesPenugasanCommand extends Command
{
    protected $signature = 'floodsense:proses-penugasan';

    protected $description = 'Kedaluwarsakan tawaran relawan, cari relawan lagi, dan hitung ulang skor SAW';

    public function handle(ProsesPenugasanService $service): int
    {
        $hasil = $service->jalankan();

        $this->info("Tawaran kedaluwarsa: {$hasil['kedaluwarsa']}");
        $this->info("Tawaran baru: {$hasil['tawaran_baru']}");
        $this->info("Skor diperbarui: {$hasil['skor_diperbarui']}");

        return self::SUCCESS;
    }
}
