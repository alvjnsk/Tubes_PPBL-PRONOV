<?php

namespace App\Modules\Assistance;

use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Notifikasi extends Model
{
    protected $table = 'notifikasi';

    protected $primaryKey = 'id_notifikasi';

    public const CREATED_AT = 'dibuat_pada';

    public const UPDATED_AT = null;

    protected $attributes = ['sudah_dibaca' => false];

    protected $fillable = ['id_user', 'pesan', 'sudah_dibaca'];

    protected function casts(): array
    {
        return ['sudah_dibaca' => 'boolean'];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'id_user');
    }
}
