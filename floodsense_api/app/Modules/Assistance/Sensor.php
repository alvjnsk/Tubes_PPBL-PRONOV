<?php

namespace App\Modules\Assistance;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Sensor extends Model
{
    protected $table = 'sensor';

    protected $primaryKey = 'id_sensor';

    public $timestamps = false;

    public const AKTIF = 'Aktif';

    public const NONAKTIF = 'Nonaktif';

    protected $attributes = ['status_perangkat' => self::AKTIF];

    protected $fillable = [
        'nama_lokasi', 'latitude', 'longitude', 'status_perangkat', 'batas_ambang', 'api_token',
    ];

    protected $hidden = ['api_token'];

    protected function casts(): array
    {
        return ['latitude' => 'float', 'longitude' => 'float', 'batas_ambang' => 'float'];
    }

    // Token sensor simulasi diturunkan dari APP_KEY, sehingga simulator bisa
    // menghitungnya ulang tanpa menyimpan token asli di database atau repo.
    public static function tokenSimulasi(string $namaLokasi): string
    {
        return hash_hmac('sha256', 'sensor-simulasi|'.$namaLokasi, (string) config('app.key'));
    }

    public function riwayat(): HasMany
    {
        return $this->hasMany(RiwayatSensor::class, 'id_sensor');
    }
}
