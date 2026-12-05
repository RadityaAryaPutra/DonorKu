<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BloodRequest;
use App\Models\RequestResponse;
use App\Notifications\AppNotification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DonorResponseController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->role === 'pendonor', 403, 'Hanya pendonor yang dapat mengakses ini.');

        $responses = RequestResponse::with('bloodRequest.requester:id,name,phone')
            ->where('donor_id', $user->id)
            ->latest('id')
            ->get()
            ->filter(fn (RequestResponse $response) => $response->bloodRequest !== null);

        $data = $responses->map(function (RequestResponse $response) {
            $bloodRequest = $response->bloodRequest;
            $showContact = in_array($response->status, ['bersedia', 'disetujui', 'selesai'], true);

            return [
                'id' => $response->id,
                'status' => $response->status,
                'created_at' => $response->created_at,
                'request' => [
                    'id' => $bloodRequest->id,
                    'blood_type' => $bloodRequest->blood_type,
                    'rhesus' => $bloodRequest->rhesus,
                    'units_needed' => $bloodRequest->units_needed,
                    'units_fulfilled' => $bloodRequest->units_fulfilled,
                    'hospital_name' => $bloodRequest->hospital_name,
                    'hospital_address' => $bloodRequest->hospital_address,
                    'needed_until' => $bloodRequest->needed_until,
                    'status' => $bloodRequest->status,
                ],
                'contact' => $showContact ? [
                    'name' => $bloodRequest->requester->name,
                    'phone' => $bloodRequest->requester->phone,
                ] : null,
            ];
        });

        return response()->json(['data' => $data->values()]);
    }

    public function store(Request $request, BloodRequest $bloodRequest): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->role === 'pendonor', 403, 'Hanya pendonor yang dapat mengakses ini.');

        $profile = $user->donorProfile;
        abort_unless($profile, 422, 'Lengkapi profil donor terlebih dahulu.');

        [$eligible, $reason] = $profile->eligibility();
        abort_unless($eligible, 422, $reason);

        abort_unless(
            $bloodRequest->status === 'aktif'
                && $bloodRequest->needed_until->isFuture()
                && $bloodRequest->units_fulfilled < $bloodRequest->units_needed,
            422,
            'Permintaan ini tidak lagi menerima pendonor.'
        );

        abort_unless(
            $profile->canDonateTo($bloodRequest),
            422,
            'Golongan darahmu tidak cocok dengan permintaan ini.'
        );

        $response = RequestResponse::where('blood_request_id', $bloodRequest->id)
            ->where('donor_id', $user->id)
            ->first();

        if ($response && $response->status !== 'dibatalkan') {
            return response()->json([
                'message' => 'Kamu sudah menyatakan bersedia untuk permintaan ini.',
            ], 409);
        }

        if ($response) {
            $response->status = 'bersedia';
            $response->save();
        } else {
            $response = RequestResponse::forceCreate([
                'blood_request_id' => $bloodRequest->id,
                'donor_id' => $user->id,
                'status' => 'bersedia',
            ]);
        }

        $requester = $bloodRequest->requester;

        $requester->notify(new AppNotification(
            'donor_willing',
            'Ada pendonor yang bersedia',
            "{$user->name} bersedia mendonor untuk permintaan di {$bloodRequest->hospital_name}. Buka detail permintaan untuk menyetujui.",
            $bloodRequest->id,
        ));

        return response()->json([
            'message' => 'Terima kasih, kesediaanmu sudah dicatat.',
            'data' => $response,
            'contact' => [
                'name' => $requester->name,
                'phone' => $requester->phone,
            ],
        ], 201);
    }

    public function cancel(Request $request, RequestResponse $requestResponse): JsonResponse
    {
        $user = $request->user();

        abort_unless(
            (int) $requestResponse->donor_id === (int) $user->id,
            403,
            'Kamu tidak berhak membatalkan tanggapan ini.'
        );

        abort_unless(
            in_array($requestResponse->status, ['bersedia', 'disetujui'], true),
            422,
            'Tanggapan ini tidak dapat dibatalkan.'
        );

        $requestResponse->status = 'dibatalkan';
        $requestResponse->save();

        $bloodRequest = $requestResponse->bloodRequest;
        $bloodRequest?->requester?->notify(new AppNotification(
            'donor_cancelled',
            'Pendonor membatalkan',
            "{$user->name} membatalkan kesediaannya untuk permintaan di {$bloodRequest->hospital_name}.",
            $bloodRequest->id,
        ));

        return response()->json([
            'message' => 'Tanggapan dibatalkan.',
            'data' => $requestResponse,
        ]);
    }
}