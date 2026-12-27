<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

class AdminSeeder extends Seeder
{
    public function run(): void
    {
        $email = strtolower(trim((string) config('floodsense.seed_admin_email')));
        $password = (string) config('floodsense.seed_admin_password');

        if ($email === '' || strlen($password) < 8) {
            $this->command?->warn('AdminSeeder dilewati: isi FS_ADMIN_EMAIL dan FS_ADMIN_PASSWORD (min. 8 karakter) di .env.');

            return;
        }

        // Akun yang sudah ada tidak diubah.
        if (User::where('email', $email)->exists()) {
            return;
        }

        $admin = new User(['name' => 'Admin BPBD', 'email' => $email, 'password' => $password]);
        $admin->role = 'admin';
        $admin->save();
    }
}
