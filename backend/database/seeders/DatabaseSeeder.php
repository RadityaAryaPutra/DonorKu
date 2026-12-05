<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the application's database.
     *
     * Akun demo (password: password123):
     *   admin@donorku.test, pemohon@donorku.test, pendonor@donorku.test
     */
    public function run(): void
    {
        $this->call([
            AdminSeeder::class,
            DemoSeeder::class,
        ]);
    }
}