<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BloodRequest;
use App\Models\DonorProfile;
use App\Models\User;
use App\Notifications\AppNotification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminBloodRequestController extends Controller
{
    private const NOTIFY_RADIUS_KM = 20;

    public function index(Request $request): JsonResponse
    {
        $this->ensureAdmin($request);

        $status = $request->query('status', 'menunggu_verifikasi');

        $requests = BloodRequest::with('requester:id,name,phone')
            ->where('status', $status)
            ->oldest()
            ->get();

        return response()->json(['data' => $requests]);
    }

    public function verify(Request $request, BloodRequest $bloodRequest): JsonResponse
    {
        $this->ensureAdmin($request);
        $this->ensurePending($bloodRequest);

        if ($bloodRequest->needed_until->isPast()) {
            return response()->json([
                'message' => 'Batas waktu permintaan sudah lewat, tidak dapat diverifikasi.',
            ], 422);
        }

        $bloodRequest->status = 'aktif';
        $bloodRequest->verified_by = $request->user()->id;
        $bloodRequest->verified_at = now();
        $bloodRequest->rejection_reason = null;
        $bloodRequest->save();

        $bloodRequest->requester?->notify(new AppNotification(
            'request_verified',
            'Permintaan diverifikasi',
            "Permintaan darah di {$bloodRequest->hospital_name} sudah aktif dan terlihat oleh pendonor di sekitar.",
            $bloodRequest->id,
        ));

        $this->notifyMatchingDonors($bloodRequest);

        return response()->json([
            'message' => 'Permintaan diverifikasi dan kini aktif.',
            'data' => $bloodRequest,
        ]);
    }

    public function reject(Request $request, BloodRequest $bloodRequest): JsonResponse
    {
        $this->ensureAdmin($request);
        $this->ensurePending($bloodRequest);

        $data = $request->validate([
            'rejection_reason' => ['required', 'string', 'max:255'],
        ]);

        $bloodRequest->status = 'ditolak';
        $bloodRequest->verified_by = $request->user()->id;
        $bloodRequest->verified_at = now();
        $bloodRequest->rejection_reason = $data['rejection_reason'];
        $bloodRequest->save();

        $bloodRequest->requester?->notify(new AppNotification(
            'request_rejected',
            'Permintaan ditolak',
            "Permintaan darah di {$bloodRequest->hospital_name} ditolak admin. Alasan: {$data['rejection_reason']}",
            $bloodRequest->id,
        ));

        return response()->json([
            'message' => 'Permintaan ditolak.',
            'data' => $bloodRequest,
        ]);
    }

    private function notifyMatchingDonors(BloodRequest $bloodRequest): void
    {
        $label = $bloodRequest->blood_type.$bloodRequest->rhesus;

        $profiles = DonorProfile::query()
            ->where('is_available', true)
            ->whereNotNull('latitude')
            ->whereNotNull('longitude')
            ->whereRaw(
                'ST_Distance_Sphere(point(longitude, latitude), point(?, ?)) <= ?',
                [$bloodRequest->longitude, $bloodRequest->latitude, self::NOTIFY_RADIUS_KM * 1000]
            )
            ->get()
            ->filter(fn (DonorProfile $profile) => $profile->eligibility()[0]
                && $profile->canDonateTo($bloodRequest));

        if ($profiles->isEmpty()) {
            return;
        }

        User::whereIn('id', $profiles->pluck('user_id'))
            ->get()
            ->each(fn (User $donor) => $donor->notify(new AppNotification(
                'new_request',
                "Butuh darah {$label} di dekatmu",
                "{$bloodRequest->hospital_name} membutuhkan {$bloodRequest->units_needed} kantong darah {$label}. Buka Beranda untuk menanggapi.",
                $bloodRequest->id,
            )));
    }

    private function ensureAdmin(Request $request): void
    {
        abort_unless($request->user()->role === 'admin', 403, 'Hanya admin yang dapat mengakses ini.');
    }

    private function ensurePending(BloodRequest $bloodRequest): void
    {
        abort_unless(
            $bloodRequest->status === 'menunggu_verifikasi',
            422,
            'Permintaan ini sudah diproses sebelumnya.'
        );
    }
}