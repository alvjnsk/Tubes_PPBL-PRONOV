<?php

namespace Database\Seeders;

use App\Models\FloodMonitoring;
use App\Models\LaporanWarga;
use App\Models\Penanganan;
use Illuminate\Database\Seeder;

class AlvinDemoSeeder extends Seeder
{
    public function run(): void
    {
        if (app()->environment('production')) {
            throw new \RuntimeException('Seeder simulasi tidak boleh digunakan pada server produksi.');
        }

        // 1. Data Halaman Pantau
        $monitorings = [
            [
                'location_name' => 'Kab. Bandung, Bojongsoang',
                'alert_title' => 'Status Bahaya Banjir',
                'alert_prefix' => 'Ketinggian air tercatat ',
                'alert_highlight' => '50 cm',
                'alert_suffix' => ' meningkat dalam 4 jam terakhir di area Bojongsoang & sekitarnya.',
                'last_updated' => 'Data simulasi — bukan pembaruan terkini',
                'reservoir_name' => 'Waduk Saguling',
                'water_level_cm' => 75,
                'water_level_status' => 'Stabil',
                'rainfall_mm' => 100,
                'rainfall_status' => 'Tinggi',
                'cctv_location' => 'Jembatan Dayeuhkolot',
                'cctv_street_level' => 'Ketinggian jalan: 55 cm',
                'cctv_image_url' => 'https://images.unsplash.com/photo-1547683905-f686c993aae5?auto=format&fit=crop&w=900&q=80',
                'has_unread_notification' => true,
            ],
            [
                'location_name' => 'Kab. Bandung, Dayeuhkolot',
                'alert_title' => 'Status Siaga Darurat',
                'alert_prefix' => 'Genangan air mencapai ',
                'alert_highlight' => '85 cm',
                'alert_suffix' => ' di sekitar jalan utama Dayeuhkolot & permukiman RW 07.',
                'last_updated' => 'Data simulasi — bukan pembaruan terkini',
                'reservoir_name' => 'Bendung Curug',
                'water_level_cm' => 92,
                'water_level_status' => 'Waspada',
                'rainfall_mm' => 125,
                'rainfall_status' => 'Sangat Tinggi',
                'cctv_location' => 'Simpang Dayeuhkolot',
                'cctv_street_level' => 'Ketinggian jalan: 85 cm',
                'cctv_image_url' => 'https://images.unsplash.com/photo-1547683905-f686c993aae5?auto=format&fit=crop&w=900&q=80',
                'has_unread_notification' => true,
            ],
            [
                'location_name' => 'Kab. Bandung, Baleendah',
                'alert_title' => 'Status Siaga Banjir',
                'alert_prefix' => 'Tinggi muka air naik ',
                'alert_highlight' => '40 cm',
                'alert_suffix' => ' di bantaran Sungai Citarum wilayah Baleendah.',
                'last_updated' => 'Data simulasi — bukan pembaruan terkini',
                'reservoir_name' => 'Waduk Saguling',
                'water_level_cm' => 78,
                'water_level_status' => 'Stabil',
                'rainfall_mm' => 88,
                'rainfall_status' => 'Tinggi',
                'cctv_location' => 'Jembatan Baleendah',
                'cctv_street_level' => 'Ketinggian jalan: 40 cm',
                'cctv_image_url' => 'https://images.unsplash.com/photo-1547683905-f686c993aae5?auto=format&fit=crop&w=900&q=80',
                'has_unread_notification' => false,
            ],
            [
                'location_name' => 'Kab. Bandung, Rancaekek',
                'alert_title' => 'Status Waspada Genangan',
                'alert_prefix' => 'Ketinggian air tercatat ',
                'alert_highlight' => '25 cm',
                'alert_suffix' => ' di jalur arteri Rancaekek akibat hujan intensitas sedang.',
                'last_updated' => 'Data simulasi — bukan pembaruan terkini',
                'reservoir_name' => 'Hulu Cikeruh',
                'water_level_cm' => 60,
                'water_level_status' => 'Aman',
                'rainfall_mm' => 65,
                'rainfall_status' => 'Sedang',
                'cctv_location' => 'Underpass Rancaekek',
                'cctv_street_level' => 'Ketinggian jalan: 25 cm',
                'cctv_image_url' => 'https://images.unsplash.com/photo-1547683905-f686c993aae5?auto=format&fit=crop&w=900&q=80',
                'has_unread_notification' => false,
            ],
        ];

        foreach ($monitorings as $item) {
            FloodMonitoring::updateOrCreate(['location_name' => $item['location_name']], $item);
        }

        // 2. Data Halaman Verifikasi Laporan
        if (LaporanWarga::count() === 0) {
            LaporanWarga::insert([
                [
                    'initials' => 'BS',
                    'reporter_name' => 'Budi S.',
                    'time_ago' => '5 mnt lalu',
                    'location' => 'Jl. Sukabirus, Bojongsoang',
                    'district' => 'Bojongsoang',
                    'water_level_cm' => 70,
                    'severity' => 'critical',
                    'road_access' => 'Terputus',
                    'is_road_blocked' => true,
                    'image_url' => 'https://images.unsplash.com/photo-1547683905-f686c993aae5?auto=format&fit=crop&w=900&q=80',
                    'is_verified' => false,
                    'created_at' => now(),
                    'updated_at' => now(),
                ],
                [
                    'initials' => 'SA',
                    'reporter_name' => 'Siti A.',
                    'time_ago' => '18 mnt lalu',
                    'location' => 'Kp. Cienteung, Baleendah',
                    'district' => 'Baleendah',
                    'water_level_cm' => 45,
                    'severity' => 'warning',
                    'road_access' => 'Roda 2 Tinggi',
                    'is_road_blocked' => false,
                    'image_url' => 'https://images.unsplash.com/photo-1583245177184-4ab54e3c674f?auto=format&fit=crop&w=900&q=80',
                    'is_verified' => false,
                    'created_at' => now(),
                    'updated_at' => now(),
                ],
                [
                    'initials' => 'AF',
                    'reporter_name' => 'Ahmad F.',
                    'time_ago' => '32 mnt lalu',
                    'location' => 'Jl. Raya Bojongsoang',
                    'district' => 'Bojongsoang',
                    'water_level_cm' => 30,
                    'severity' => 'normal',
                    'road_access' => 'Bisa Roda 4',
                    'is_road_blocked' => false,
                    'image_url' => null,
                    'is_verified' => false,
                    'created_at' => now(),
                    'updated_at' => now(),
                ],
                [
                    'initials' => 'RN',
                    'reporter_name' => 'Rina N.',
                    'time_ago' => '1 jam lalu',
                    'location' => 'Jl. Cisirung, Dayeuhkolot',
                    'district' => 'Dayeuhkolot',
                    'water_level_cm' => 60,
                    'severity' => 'critical',
                    'road_access' => 'Terputus',
                    'is_road_blocked' => true,
                    'image_url' => null,
                    'is_verified' => true,
                    'created_at' => now(),
                    'updated_at' => now(),
                ],
            ]);
        }

        // 3. Data Halaman Penanganan
        if (Penanganan::count() === 0) {
            Penanganan::insert([
                [
                    'status_label' => 'KRITIS',
                    'location' => 'Dayeuhkolot RW 07',
                    'title' => "Evakuasi Warga\nDayeuhkolot",
                    'progress_percent' => 65,
                    'team_code' => 'A1',
                    'team_name' => 'Tim Alfa-1',
                    'team_status_note' => 'OTW (8 mnt)',
                    'created_at' => now(),
                    'updated_at' => now(),
                ],
                [
                    'status_label' => 'AKTIF',
                    'location' => 'Bojongsoang Gang PGA',
                    'title' => 'Pompa Air Bojongsoang',
                    'progress_percent' => 80,
                    'team_code' => 'B2',
                    'team_name' => 'Tim Bravo-2',
                    'team_status_note' => '2 Pompa Jalan',
                    'created_at' => now(),
                    'updated_at' => now(),
                ],
            ]);
        }
    }
}
