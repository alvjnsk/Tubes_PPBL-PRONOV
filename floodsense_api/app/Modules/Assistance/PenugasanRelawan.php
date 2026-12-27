<?php

namespace App\Modules\Assistance;

use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PenugasanRelawan extends Model
{
    protected $table = 'penugasan_relawan';

    protected $primaryKey = 'id_penugasan';

    public $timestamps = false;

    public const MENUNGGU = 'Menunggu Respons';

    public const DITERIMA = 'Diterima';

    public const DITOLAK = 'Ditolak';

    public const KEDALUWARSA = 'Kedaluwarsa';

    public const SELESAI = 'Selesai';

    public const STATUS = [self::MENUNGGU, self::DITERIMA, self::DITOLAK, self::KEDALUWARSA, self::SELESAI];

    protected $attributes = ['status_penugasan' => self::MENUNGGU];

    protected $fillable = [
        'id_bantuan', 'id_user', 'jarak_km', 'skor_kecocokan', 'status_penugasan',
        'waktu_ditugaskan', 'waktu_respon', 'waktu_selesai',
    ];

    protected function casts(): array
    {
        return [
            'jarak_km' => 'float', 'skor_kecocokan' => 'float', 'waktu_ditugaskan' => 'datetime',
            'waktu_respon' => 'datetime', 'waktu_selesai' => 'datetime',
        ];
    }

    public function permintaan(): BelongsTo
    {
        return $this->belongsTo(PermintaanBantuan::class, 'id_bantuan');
    }

    public function relawan(): BelongsTo
    {
        return $this->belongsTo(User::class, 'id_user');
    }
}
