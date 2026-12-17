<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class FloodMonitoring extends Model
{
    protected $guarded = ['id'];

    protected $casts = [
        'water_level_cm' => 'integer',
        'rainfall_mm' => 'integer',
        'has_unread_notification' => 'boolean',
    ];
}