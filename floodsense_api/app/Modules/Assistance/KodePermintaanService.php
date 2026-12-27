<?php

namespace App\Modules\Assistance;

use DateTimeInterface;

/** Kode FS-YYMM-NNNN; nomor urut mulai dari 0001 setiap bulan. */
class KodePermintaanService
{
    // Tidak mengunci sendiri: pemanggil yang mengantrekan (lihat PermintaanService).
    public function berikutnya(DateTimeInterface $waktu): string
    {
        $awalan = 'FS-'.$waktu->format('ym').'-';

        // Urut panjang dulu agar 10000 dianggap lebih besar dari 9999.
        $terakhir = PermintaanBantuan::where('kode_permintaan', 'like', $awalan.'%')
            ->orderByRaw('LENGTH(kode_permintaan) DESC')
            ->orderByDesc('kode_permintaan')
            ->value('kode_permintaan');

        $nomor = $terakhir === null ? 1 : (int) substr($terakhir, strlen($awalan)) + 1;

        return $awalan.sprintf('%04d', $nomor);
    }
}
