<?php

namespace App\Modules\Assistance;

use RuntimeException;

/** Verifikasi atau penolakan hanya berlaku untuk permintaan berstatus Menunggu Verifikasi. */
class StatusBukanMenungguException extends RuntimeException
{
    public function __construct(public readonly string $kodePermintaan, public readonly string $statusSekarang)
    {
        parent::__construct("Permintaan {$kodePermintaan} berstatus {$statusSekarang}, bukan Menunggu Verifikasi.");
    }
}
