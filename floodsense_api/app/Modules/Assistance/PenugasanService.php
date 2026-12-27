<?php

namespace App\Modules\Assistance;

use App\Models\User;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Support\Facades\DB;
use Throwable;

/**
 * Alur penugasan relawan: terima/tolak, berangkat, selesai.
 * Setiap perubahan memakai transaksi dan mengunci baris penugasan dan permintaannya.
 */
class PenugasanService
{
    public function __construct(private MatchingService $matching) {}

    /** Tawaran dan tugas aktif milik relawan; tawaran baru di atas. */
    public function daftar(User $relawan): Collection
    {
        return PenugasanRelawan::with('permintaan')
            ->where('id_user', $relawan->getKey())
            ->whereIn('status_penugasan', [PenugasanRelawan::MENUNGGU, PenugasanRelawan::DITERIMA])
            ->orderByRaw('status_penugasan = ? desc', [PenugasanRelawan::MENUNGGU])
            ->orderByDesc('waktu_ditugaskan')
            ->orderByDesc('id_penugasan')
            ->get();
    }

    /**
     * @throws ModelNotFoundException
     * @throws PenugasanBukanMilikException
     * @throws StatusPenugasanTidakSesuaiException
     */
    public function terima(int $id, User $relawan): PenugasanRelawan
    {
        return DB::transaction(function () use ($id, $relawan) {
            [$tugas, $permintaan] = $this->kunci($id, $relawan);
            $this->wajib($tugas, $permintaan, PenugasanRelawan::MENUNGGU, PermintaanBantuan::DITERIMA);

            $tugas->update(['status_penugasan' => PenugasanRelawan::DITERIMA, 'waktu_respon' => now()]);
            $this->ubahProfil($relawan, ProfilRelawan::BERTUGAS);
            $this->ubahPermintaan($permintaan, PermintaanBantuan::RELAWAN_DITEMUKAN, $relawan);

            return $tugas;
        });
    }

    /**
     * Status permintaan tidak berubah; relawan berikutnya langsung ditawari.
     *
     * @throws ModelNotFoundException
     * @throws PenugasanBukanMilikException
     * @throws StatusPenugasanTidakSesuaiException
     */
    public function tolak(int $id, User $relawan): PenugasanRelawan
    {
        $tugas = DB::transaction(function () use ($id, $relawan) {
            [$tugas, $permintaan] = $this->kunci($id, $relawan);
            $this->wajib($tugas, $permintaan, PenugasanRelawan::MENUNGGU);

            $tugas->update(['status_penugasan' => PenugasanRelawan::DITOLAK, 'waktu_respon' => now()]);

            return $tugas;
        });

        // Di luar transaksi: gagal mencari relawan berikutnya tidak boleh membatalkan penolakan.
        try {
            $this->matching->tawarkan($tugas->permintaan()->firstOrFail());
        } catch (Throwable $e) {
            report($e);
        }

        return $tugas;
    }

    /**
     * @throws ModelNotFoundException
     * @throws PenugasanBukanMilikException
     * @throws StatusPenugasanTidakSesuaiException
     */
    public function berangkat(int $id, User $relawan): PenugasanRelawan
    {
        return DB::transaction(function () use ($id, $relawan) {
            [$tugas, $permintaan] = $this->kunci($id, $relawan);
            $this->wajib($tugas, $permintaan, PenugasanRelawan::DITERIMA, PermintaanBantuan::RELAWAN_DITEMUKAN);

            $this->ubahPermintaan($permintaan, PermintaanBantuan::DALAM_PERJALANAN, $relawan);

            return $tugas;
        });
    }

    /**
     * @throws ModelNotFoundException
     * @throws PenugasanBukanMilikException
     * @throws StatusPenugasanTidakSesuaiException
     */
    public function selesai(int $id, User $relawan): PenugasanRelawan
    {
        return DB::transaction(function () use ($id, $relawan) {
            [$tugas, $permintaan] = $this->kunci($id, $relawan);
            $this->wajib($tugas, $permintaan, PenugasanRelawan::DITERIMA, PermintaanBantuan::DALAM_PERJALANAN);

            $tugas->update(['status_penugasan' => PenugasanRelawan::SELESAI, 'waktu_selesai' => now()]);
            $this->ubahPermintaan($permintaan, PermintaanBantuan::SELESAI, $relawan);
            $this->ubahProfil($relawan, ProfilRelawan::TERSEDIA);

            return $tugas;
        });
    }

    /** @return array{0: PenugasanRelawan, 1: PermintaanBantuan} */
    private function kunci(int $id, User $relawan): array
    {
        $tugas = PenugasanRelawan::whereKey($id)->lockForUpdate()->firstOrFail();

        if ((int) $tugas->id_user !== (int) $relawan->getKey()) {
            throw new PenugasanBukanMilikException;
        }

        $permintaan = PermintaanBantuan::whereKey($tugas->id_bantuan)->lockForUpdate()->firstOrFail();

        return [$tugas, $permintaan];
    }

    private function wajib(PenugasanRelawan $tugas, PermintaanBantuan $permintaan, string $statusTugas, ?string $statusBantuan = null): void
    {
        if ($tugas->status_penugasan === $statusTugas
            && ($statusBantuan === null || $permintaan->status_bantuan === $statusBantuan)) {
            return;
        }

        $syarat = "penugasan {$statusTugas}".($statusBantuan ? " dengan permintaan {$statusBantuan}" : '');

        throw new StatusPenugasanTidakSesuaiException($tugas->status_penugasan, $permintaan->status_bantuan, $syarat);
    }

    private function ubahPermintaan(PermintaanBantuan $permintaan, string $status, User $relawan): void
    {
        $permintaan->update(['status_bantuan' => $status]);
        $permintaan->riwayat()->create(['id_user' => $relawan->getKey(), 'status' => $status]);
    }

    private function ubahProfil(User $relawan, string $status): void
    {
        ProfilRelawan::where('id_user', $relawan->getKey())->update(['status_ketersediaan' => $status]);
    }
}
