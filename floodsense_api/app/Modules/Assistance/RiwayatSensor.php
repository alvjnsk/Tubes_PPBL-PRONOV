<?php

namespace App\Modules\Assistance;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class RiwayatSensor extends Model
{
    protected $table = 'riwayat_sensor';

    protected $primaryKey = 'id_riwayat_sensor';

    public $timestamps = false;

    protected $fillable = ['id_sensor', 'ketinggian_air', 'waktu_catat'];

    protected function casts(): array
    {
        return ['ketinggian_air' => 'float', 'waktu_catat' => 'datetime'];
    }

    public function sensor(): BelongsTo
    {
        return $this->belongsTo(Sensor::class, 'id_sensor');
    }
}
