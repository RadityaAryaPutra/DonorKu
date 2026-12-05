<?php

namespace Database\Seeders;

use App\Models\BloodRequest;
use App\Models\DonorProfile;
use App\Models\RequestResponse;
use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Seeder;

class DemoSeeder extends Seeder
{
    public function run(): void
    {
        Model::unguarded(function () {
            $admin = User::where('email', 'admin@donorku.test')->first();

            // Pemohon
            $pemohon = $this->user('Pemohon Demo', 'pemohon@donorku.test', '081211110001', 'pemohon');
            $siti = $this->user('Siti Rahmawati', 'siti@donorku.test', '081211110002', 'pemohon');

            // Pendonor (sekitar Darmo, Surabaya)
            $demo = $this->user('Pendonor Demo', 'pendonor@donorku.test', '081222220001', 'pendonor');
            $andi = $this->user('Andi Pratama', 'andi@donorku.test', '081222220002', 'pendonor');
            $dewi = $this->user('Dewi Lestari', 'dewi@donorku.test', '081222220003', 'pendonor');
            $rizky = $this->user('Rizky Maulana', 'rizky@donorku.test', '081222220004', 'pendonor');
            $fajar = $this->user('Fajar Nugroho', 'fajar@donorku.test', '081222220005', 'pendonor');
            $nadia = $this->user('Nadia Putri', 'nadia@donorku.test', '081222220006', 'pendonor');

            // Profil donor: [user, golongan, rhesus, lat, lng, hari sejak donor terakhir]
            $this->donor($demo, 'O', '-', -7.2800, 112.7450, null);
            $this->donor($andi, 'A', '+', -7.2760, 112.7420, 10);   // belum layak
            $this->donor($dewi, 'B', '+', -7.2850, 112.7500, 120);
            $this->donor($rizky, 'AB', '-', -7.2700, 112.7350, 200);
            $this->donor($fajar, 'A', '-', -7.2900, 112.7400, 30);  // belum layak
            $this->donor($nadia, 'O', '+', -7.2750, 112.7480, 150);

            $verified = [
                'verified_by' => $admin?->id,
                'verified_at' => now()->subDay(),
            ];

            // 1. O+ aktif, dekat pendonor demo
            $o = $this->request($pemohon, 'Bpk. S.', [
                'blood_type' => 'O', 'rhesus' => '+', 'units_needed' => 2, 'units_fulfilled' => 0,
                'hospital_name' => 'RSUD Dr. Soetomo',
                'hospital_address' => 'Jl. Mayjen Prof. Dr. Moestopo, Surabaya',
                'latitude' => -7.2689, 'longitude' => 112.7585,
                'needed_until' => now()->addDays(3),
                'notes' => 'Operasi terjadwal, mohon bantuannya.',
                'status' => 'aktif',
            ] + $verified);

            // 2. A+ aktif
            $this->request($siti, 'Ibu R.', [
                'blood_type' => 'A', 'rhesus' => '+', 'units_needed' => 1, 'units_fulfilled' => 0,
                'hospital_name' => 'RS Siloam Surabaya',
                'hospital_address' => 'Jl. Raya Gubeng, Surabaya',
                'latitude' => -7.2631, 'longitude' => 112.7384,
                'needed_until' => now()->addDays(3),
                'status' => 'aktif',
            ] + $verified);

            // 3. O+ aktif tapi jauh (di luar radius awal)
            $this->request($siti, 'An. D.', [
                'blood_type' => 'O', 'rhesus' => '+', 'units_needed' => 1, 'units_fulfilled' => 0,
                'hospital_name' => 'RS Islam Jemursari',
                'hospital_address' => 'Jl. Raya Jemursari, Surabaya',
                'latitude' => -7.3275, 'longitude' => 112.7480,
                'needed_until' => now()->addDays(5),
                'status' => 'aktif',
            ] + $verified);

            // 4 & 5. Menunggu verifikasi (untuk didemokan di panel admin)
            $this->request($pemohon, 'Bpk. H.', [
                'blood_type' => 'B', 'rhesus' => '+', 'units_needed' => 3, 'units_fulfilled' => 0,
                'hospital_name' => 'RS Husada Utama',
                'hospital_address' => 'Jl. Prof. Dr. Moestopo, Surabaya',
                'latitude' => -7.2652, 'longitude' => 112.7488,
                'needed_until' => now()->addDays(4),
                'status' => 'menunggu_verifikasi',
            ]);
            $this->request($siti, 'Ny. T.', [
                'blood_type' => 'O', 'rhesus' => '-', 'units_needed' => 1, 'units_fulfilled' => 0,
                'hospital_name' => 'RS Siloam Surabaya',
                'hospital_address' => 'Jl. Raya Gubeng, Surabaya',
                'latitude' => -7.2631, 'longitude' => 112.7384,
                'needed_until' => now()->addDays(2),
                'status' => 'menunggu_verifikasi',
            ]);

            // 6. Terpenuhi (riwayat donor selesai)
            $done = $this->request($pemohon, 'Bpk. M.', [
                'blood_type' => 'A', 'rhesus' => '+', 'units_needed' => 2, 'units_fulfilled' => 2,
                'hospital_name' => 'RSUD Dr. Soetomo',
                'hospital_address' => 'Jl. Mayjen Prof. Dr. Moestopo, Surabaya',
                'latitude' => -7.2689, 'longitude' => 112.7585,
                'needed_until' => now()->subDays(2),
                'status' => 'terpenuhi',
            ] + $verified);

            // 7. Ditolak admin
            $this->request($siti, 'An. K.', [
                'blood_type' => 'AB', 'rhesus' => '-', 'units_needed' => 1, 'units_fulfilled' => 0,
                'hospital_name' => 'RS Husada Utama',
                'latitude' => -7.2652, 'longitude' => 112.7488,
                'needed_until' => now()->addDays(2),
                'status' => 'ditolak',
                'rejection_reason' => 'Data pasien belum lengkap, mohon ajukan ulang.',
            ] + $verified);

            // 8. Kedaluwarsa
            $this->request($pemohon, 'Ibu L.', [
                'blood_type' => 'A', 'rhesus' => '+', 'units_needed' => 1, 'units_fulfilled' => 0,
                'hospital_name' => 'RS Siloam Surabaya',
                'latitude' => -7.2631, 'longitude' => 112.7384,
                'needed_until' => now()->subDays(3),
                'status' => 'kedaluwarsa',
            ] + $verified);

            // Tanggapan: dua donor selesai pada permintaan terpenuhi,
            // satu pendonor bersedia pada permintaan O+ yang aktif.
            $this->response($done, $andi, 'selesai');
            $this->response($done, $fajar, 'selesai');
            $this->response($o, $nadia, 'bersedia');
        });
    }

    private function user(string $name, string $email, string $phone, string $role): User
    {
        return User::updateOrCreate(
            ['email' => $email],
            [
                'name' => $name,
                'phone' => $phone,
                'role' => $role,
                'password' => 'password123',
            ]
        );
    }

    private function donor(User $user, string $type, string $rhesus, float $lat, float $lng, ?int $daysAgo): void
    {
        DonorProfile::updateOrCreate(
            ['user_id' => $user->id],
            [
                'blood_type' => $type,
                'rhesus' => $rhesus,
                'latitude' => $lat,
                'longitude' => $lng,
                'last_donation_date' => $daysAgo === null ? null : now()->subDays($daysAgo)->toDateString(),
                'is_available' => true,
            ]
        );
    }

    private function request(User $requester, string $patient, array $attributes): BloodRequest
    {
        return BloodRequest::updateOrCreate(
            [
                'requester_id' => $requester->id,
                'patient_initial' => $patient,
                'hospital_name' => $attributes['hospital_name'],
            ],
            $attributes
        );
    }

    private function response(BloodRequest $request, User $donor, string $status): void
    {
        RequestResponse::updateOrCreate(
            ['blood_request_id' => $request->id, 'donor_id' => $donor->id],
            ['status' => $status]
        );
    }
}