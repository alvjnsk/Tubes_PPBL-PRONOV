<?php

namespace Database\Seeders;

use App\Models\User;

trait BuatAkunUji
{
    public const SANDI_UJI = 'password123';

    private function akunUji(string $email, string $nama, string $peran, string $telepon): User
    {
        $user = User::firstOrNew(['email' => $email]);

        if (! $user->exists) {
            $user->fill(['name' => $nama, 'phone' => $telepon, 'password' => self::SANDI_UJI, 'consented_at' => now()]);
            $user->role = $peran;
            $user->save();
        }

        return $user;
    }
}
