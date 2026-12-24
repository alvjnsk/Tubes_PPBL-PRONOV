<?php

namespace App\Modules\Assistance;

use RuntimeException;

/** Aksi penugasan tidak boleh dilakukan pada status penugasan atau permintaan yang sekarang. */
class StatusPenugasanTidakSesuaiException extends RuntimeException
{
    public function __construct(
        public readonly string $statusPenugasan,
        public readonly string $statusBantuan,
        string $syarat,
    ) {
        parent::__construct("Aksi ini hanya bisa untuk {$syarat}. Sekarang penugasan {$statusPenugasan}, permintaan {$statusBantuan}.");
    }
}
