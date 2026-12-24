<?php

namespace App\Modules\Assistance;

use RuntimeException;

/** Relawan yang sedang Bertugas tidak boleh mengubah ketersediaannya. */
class RelawanSedangBertugasException extends RuntimeException
{
    public function __construct()
    {
        parent::__construct('Kamu sedang bertugas. Selesaikan tugas dulu sebelum mengubah ketersediaan.');
    }
}
