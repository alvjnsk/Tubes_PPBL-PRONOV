<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class LaporanWarga extends Model
{
    protected $guarded = ['id'];

    protected $casts = [
        'water_level_cm' => 'integer',
        'is_road_blocked' => 'boolean',
        'is_verified' => 'boolean',
    ];
}