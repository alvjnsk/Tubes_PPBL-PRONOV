<?php
return [
 'admin_invite'=>env('FLOODSENSE_ADMIN_INVITE',''),
 'regions'=>['Braga','Cikapundung','Bojongsoang','Dayeuhkolot','Baleendah','Wilayah lainnya'],
 // Akun admin awal untuk AdminSeeder.
 'seed_admin_email'=>env('FS_ADMIN_EMAIL'),
 'seed_admin_password'=>env('FS_ADMIN_PASSWORD'),
 // Sensor yang dipakai untuk C4: radius dan umur pembacaan terakhir.
 'radius_sensor_km'=>(float) env('FS_RADIUS_SENSOR_KM', 3),
 'sensor_max_umur_menit'=>(int) env('FS_SENSOR_MAX_UMUR_MENIT', 15),
 // Radius pencarian relawan: dicoba dulu radius biasa, lalu diperluas satu kali ke radius maksimum.
 'matching_radius_km'=>(float) env('FS_MATCHING_RADIUS_KM', 5),
 'matching_radius_maks_km'=>(float) env('FS_MATCHING_RADIUS_MAKS_KM', 10),
 // Batas waktu relawan merespons tawaran sebelum menjadi Kedaluwarsa.
 'tawaran_batas_menit'=>(int) env('FS_TAWARAN_BATAS_MENIT', 5),
 // Batas koordinat Kota Bandung (perkiraan, berbentuk kotak).
 'batas_kota'=>['lat'=>[-7.05, -6.82], 'lng'=>[107.50, 107.76]],
];
