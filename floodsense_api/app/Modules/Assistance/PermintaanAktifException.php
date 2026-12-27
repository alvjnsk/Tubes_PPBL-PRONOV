<?php

namespace App\Modules\Assistance;

use RuntimeException;

class PermintaanAktifException extends RuntimeException
{
    public function __construct(public readonly string $kodePermintaan)
    {
        parent::__construct('Kamu masih punya permintaan aktif.');
    }
}
