<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Penanganan extends Model
{
    protected $guarded = ['id'];

    protected $casts = [
        'progress_percent' => 'integer',
    ];
}