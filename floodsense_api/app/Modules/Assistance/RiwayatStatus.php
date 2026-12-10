<?php

namespace App\Modules\Assistance;

use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class RiwayatStatus extends Model
{
    protected $table = 'riwayat_status';

    protected $primaryKey = 'id_riwayat';

    public const CREATED_AT = 'dibuat_pada';

    public const UPDATED_AT = null;

    protected $fillable = ['id_bantuan', 'id_user', 'status', 'catatan', 'dibuat_pada'];

    public function permintaan(): BelongsTo
    {
        return $this->belongsTo(PermintaanBantuan::class, 'id_bantuan');
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'id_user');
    }
}
