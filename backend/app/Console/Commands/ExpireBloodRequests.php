<?php

namespace App\Console\Commands;

use App\Models\BloodRequest;
use App\Notifications\AppNotification;
use Illuminate\Console\Command;

class ExpireBloodRequests extends Command
{
    protected $signature = 'requests:expire';

    protected $description = 'Tandai permintaan darah yang melewati batas waktu sebagai kedaluwarsa';

    public function handle(): int
    {
        $overdue = BloodRequest::with('requester')
            ->whereIn('status', ['menunggu_verifikasi', 'aktif'])
            ->where('needed_until', '<', now())
            ->get();

        foreach ($overdue as $bloodRequest) {
            $bloodRequest->status = 'kedaluwarsa';
            $bloodRequest->save();

            $bloodRequest->requester?->notify(new AppNotification(
                'request_expired',
                'Permintaan kedaluwarsa',
                "Permintaan darah di {$bloodRequest->hospital_name} sudah melewati batas waktu.",
                $bloodRequest->id,
            ));
        }

        $this->info("{$overdue->count()} permintaan ditandai kedaluwarsa.");

        return self::SUCCESS;
    }
}