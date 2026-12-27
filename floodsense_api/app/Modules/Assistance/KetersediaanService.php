<?php

namespace App\Modules\Assistance;

use App\Models\User;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

class KetersediaanService
{
    /** Profil relawan; jika belum ada, kembalikan nilai awal tanpa menyimpannya. */
    public function lihat(User $relawan): ProfilRelawan
    {
        return ProfilRelawan::where('id_user', $relawan->getKey())->first()
            ?? new ProfilRelawan(['id_user' => $relawan->getKey()]);
    }

    /**
     * Profil dibuat otomatis jika belum ada. Lokasi hanya diubah bila dikirim.
     *
     * @throws RelawanSedangBertugasException
     */
    public function ubah(User $relawan, string $status, ?float $lat, ?float $lng): ProfilRelawan
    {
        return DB::transaction(function () use ($relawan, $status, $lat, $lng) {
            $profil = $this->kunciProfil($relawan);

            if ($profil->status_ketersediaan === ProfilRelawan::BERTUGAS) {
                throw new RelawanSedangBertugasException;
            }

            $profil->status_ketersediaan = $status;
            if ($lat !== null && $lng !== null) {
                $profil->latitude_terkini = $lat;
                $profil->longitude_terkini = $lng;
            }
            $profil->save();

            return $profil;
        });
    }

    private function kunciProfil(User $relawan): ProfilRelawan
    {
        try {
            ProfilRelawan::firstOrCreate(['id_user' => $relawan->getKey()]);
        } catch (UniqueConstraintViolationException) {
            // Dibuat oleh permintaan lain di waktu yang sama; cukup dibaca ulang.
        }

        return ProfilRelawan::where('id_user', $relawan->getKey())->lockForUpdate()->firstOrFail();
    }
}
