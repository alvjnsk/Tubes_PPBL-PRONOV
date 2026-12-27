<?php

namespace App\Modules\Assistance;

use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ProfilRelawan extends Model
{
    protected $table = 'profil_relawan';

    protected $primaryKey = 'id_relawan';

    public $timestamps = false;

    public const TERSEDIA = 'Tersedia';

    public const BERTUGAS = 'Bertugas';

    public const TIDAK_TERSEDIA = 'Tidak Tersedia';

    public const STATUS = [self::TERSEDIA, self::BERTUGAS, self::TIDAK_TERSEDIA];

    protected $attributes = ['status_ketersediaan' => self::TIDAK_TERSEDIA];

    protected $fillable = [
        'id_user', 'keahlian', 'perlengkapan', 'kecamatan',
        'status_ketersediaan', 'latitude_terkini', 'longitude_terkini',
    ];

    protected function casts(): array
    {
        return ['latitude_terkini' => 'float', 'longitude_terkini' => 'float'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'id_user');
    }
}
