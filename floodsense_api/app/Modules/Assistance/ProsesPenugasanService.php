<?php

namespace App\Modules\Assistance;

use Throwable;

/**
 * Pekerjaan terjadwal (tiap 5 menit): tawaran kedaluwarsa, cari relawan lagi,
 * lalu hitung ulang skor SAW karena waktu tunggu bertambah.
 */
class ProsesPenugasanService
{
    public function __construct(
        private MatchingService $matching,
        private SawService $saw,
    ) {}

    /** @return array{kedaluwarsa: int, tawaran_baru: int, skor_diperbarui: int} */
    public function jalankan(): array
    {
        return [
            'kedaluwarsa' => $this->kedaluwarsakan(),
            'tawaran_baru' => $this->tawarkanUlang(),
            'skor_diperbarui' => $this->hitungUlangSkor(),
        ];
    }

    /** Tawaran Menunggu Respons yang sudah melewati batas menjadi Kedaluwarsa; waktu_respon tetap kosong. */
    public function kedaluwarsakan(): int
    {
        $batas = now()->subMinutes((int) config('floodsense.tawaran_batas_menit'));

        // Satu UPDATE: baris yang sedang dikunci PenugasanService::terima menunggu, lalu
        // status yang sudah Diterima tidak lagi cocok dengan syarat Menunggu Respons.
        return PenugasanRelawan::where('status_penugasan', PenugasanRelawan::MENUNGGU)
            ->where('waktu_ditugaskan', '<=', $batas)
            ->update(['status_penugasan' => PenugasanRelawan::KEDALUWARSA]);
    }

    /** Permintaan Diterima tanpa penugasan aktif ditawarkan lagi; yang paling mendesak lebih dulu. */
    public function tawarkanUlang(): int
    {
        $permintaan = PermintaanBantuan::where('status_bantuan', PermintaanBantuan::DITERIMA)
            ->whereDoesntHave('penugasan', fn ($q) => $q->whereIn(
                'status_penugasan', [PenugasanRelawan::MENUNGGU, PenugasanRelawan::DITERIMA],
            ))
            ->orderByDesc('skor_prioritas')
            ->orderBy('dibuat_pada')
            ->orderBy('id_bantuan')
            ->get();

        $baru = 0;
        foreach ($permintaan as $p) {
            // Satu permintaan gagal tidak menghentikan yang lain.
            try {
                if ($this->matching->tawarkan($p) !== null) {
                    $baru++;
                }
            } catch (Throwable $e) {
                report($e);
            }
        }

        return $baru;
    }

    /** Skor dan tingkat semua permintaan yang belum Selesai/Ditolak; status tidak diubah. */
    public function hitungUlangSkor(): int
    {
        $diperbarui = 0;

        PermintaanBantuan::whereNotIn('status_bantuan', PermintaanBantuan::TUTUP)
            ->lazyById(200, 'id_bantuan')
            ->each(function (PermintaanBantuan $p) use (&$diperbarui) {
                try {
                    $menit = max(0, (int) floor($p->dibuat_pada->diffInMinutes(now())));
                    $hasil = $this->saw->hitung(
                        $p->jumlah_orang, $p->kondisi_rentan, $p->kategori_bantuan, $p->ketinggian_air, $menit,
                    );

                    // save() hanya menulis kolom yang berubah, jadi status tidak tertimpa.
                    $p->skor_prioritas = $hasil['skor'];
                    $p->tingkat_prioritas = $hasil['tingkat'];
                    if ($p->isDirty()) {
                        $p->save();
                        $diperbarui++;
                    }
                } catch (Throwable $e) {
                    report($e);
                }
            });

        return $diperbarui;
    }
}
