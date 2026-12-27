<?php

namespace App\Modules\Assistance;

use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class PermintaanBantuan extends Model
{
    protected $table = 'permintaan_bantuan';

    protected $primaryKey = 'id_bantuan';

    public const CREATED_AT = 'dibuat_pada';

    public const UPDATED_AT = null;

    public const MENUNGGU = 'Menunggu Verifikasi'; // BARU

    public const DITERIMA = 'Permintaan Diterima';

    public const RELAWAN_DITEMUKAN = 'Relawan Ditemukan';

    public const DALAM_PERJALANAN = 'Dalam Perjalanan';

    public const DITOLAK = 'Ditolak'; // BARU

    public const SELESAI = 'Selesai';

    public const STATUS = [ // DIUBAH: tambah MENUNGGU dan DITOLAK
        self::MENUNGGU, self::DITERIMA, self::RELAWAN_DITEMUKAN,
        self::DALAM_PERJALANAN, self::DITOLAK, self::SELESAI,
    ];

    // BARU: status tertutup, tidak menghalangi warga kirim permintaan baru.
    public const TUTUP = [self::SELESAI, self::DITOLAK];

    public const TINGKAT = ['Darurat', 'Tinggi', 'Sedang'];

    public const KATEGORI = ['evakuasi', 'makanan', 'air_bersih', 'obat', 'penyelamatan'];

    public const KONDISI_RENTAN = ['lansia', 'anak', 'ibu_hamil', 'disabilitas', 'sakit'];

    protected $attributes = ['status_bantuan' => self::DITERIMA];

    protected $fillable = [
        'id_user', 'id_sensor', 'kode_permintaan', 'jumlah_orang', 'kondisi_rentan',
        'kategori_bantuan', 'deskripsi', 'latitude', 'longitude', 'kecamatan', 'kelurahan',
        'ketinggian_air', 'skor_prioritas', 'tingkat_prioritas', 'status_bantuan', 'dibuat_pada',
    ];

    protected function casts(): array
    {
        return [
            'jumlah_orang' => 'integer', 'latitude' => 'float', 'longitude' => 'float',
            'ketinggian_air' => 'float', 'skor_prioritas' => 'float',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'id_user');
    }

    public function sensor(): BelongsTo
    {
        return $this->belongsTo(Sensor::class, 'id_sensor');
    }

    public function penugasan(): HasMany
    {
        return $this->hasMany(PenugasanRelawan::class, 'id_bantuan');
    }

    public function riwayat(): HasMany
    {
        return $this->hasMany(RiwayatStatus::class, 'id_bantuan');
    }
}