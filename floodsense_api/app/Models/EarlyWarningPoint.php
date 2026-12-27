<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class EarlyWarningPoint extends Model
{
    protected $table = 'ew_points';
    protected $fillable = ['region', 'name', 'lat', 'lng', 'description', 'guidance'];
    protected $casts = ['lat' => 'float', 'lng' => 'float'];
}
