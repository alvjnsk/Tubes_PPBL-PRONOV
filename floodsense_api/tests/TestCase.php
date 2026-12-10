<?php

namespace Tests;

use Illuminate\Foundation\Testing\TestCase as BaseTestCase;
use RuntimeException;

abstract class TestCase extends BaseTestCase
{
    // Dipanggil sebelum RefreshDatabase menjalankan migrate:fresh.
    protected function setUpTraits()
    {
        $name = config('database.default');
        $db = config("database.connections.$name");

        if (($db['driver'] ?? null) !== 'sqlite' || ($db['database'] ?? null) !== ':memory:' || ! empty($db['url'])) {
            throw new RuntimeException(
                "Test dihentikan: koneksi '$name' bukan SQLite :memory:. Periksa phpunit.xml, lalu jalankan php artisan config:clear."
            );
        }

        return parent::setUpTraits();
    }
}
