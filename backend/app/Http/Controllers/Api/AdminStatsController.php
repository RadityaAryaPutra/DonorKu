<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\BloodRequest;
use App\Models\RequestResponse;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AdminStatsController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        abort_unless($request->user()->role === 'admin', 403, 'Hanya admin yang dapat mengakses ini.');

        $statuses = ['menunggu_verifikasi', 'aktif', 'terpenuhi', 'ditolak', 'kedaluwarsa'];

        $byStatus = BloodRequest::query()
            ->selectRaw('status, count(*) as total')
            ->groupBy('status')
            ->pluck('total', 'status');

        $requests = [];
        foreach ($statuses as $status) {
            $requests[$status] = (int) ($byStatus[$status] ?? 0);
        }

        $bloodTypes = BloodRequest::query()
            ->selectRaw('blood_type, rhesus, count(*) as total')
            ->groupBy('blood_type', 'rhesus')
            ->orderByDesc('total')
            ->get()
            ->map(fn ($row) => [
                'label' => $row->blood_type.$row->rhesus,
                'total' => (int) $row->total,
            ])
            ->values();

        return response()->json([
            'users' => [
                'pendonor' => User::where('role', 'pendonor')->count(),
                'pemohon' => User::where('role', 'pemohon')->count(),
            ],
            'requests' => $requests,
            'requests_total' => array_sum($requests),
            'donations_completed' => RequestResponse::where('status', 'selesai')->count(),
            'units_fulfilled' => (int) BloodRequest::sum('units_fulfilled'),
            'blood_types' => $bloodTypes,
        ]);
    }
}