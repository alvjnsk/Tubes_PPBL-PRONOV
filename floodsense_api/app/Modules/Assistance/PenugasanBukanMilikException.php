<?php

namespace App\Modules\Assistance;

use RuntimeException;

/** Penugasan milik relawan lain. */
class PenugasanBukanMilikException extends RuntimeException
{
    public function __construct()
    {
        parent::__construct('Penugasan ini bukan milik kamu.');
    }
}
