<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\LaporanWarga;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class VerifikasiController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = LaporanWarga::query();
        if ($request->user()->role === 'warga') {
            $query->where('user_id', $request->user()->id);
        }
        $reports = $query->orderByDesc('id')->get();

        return response()->json([
            'status' => 'success',
            'data' => $reports,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'location' => 'required|string|max:255',
            'district' => 'required|string|max:100',
            'water_level_cm' => 'required|integer|min:1|max:1000',
            'road_access' => 'required|string|max:100',
            'image_url' => 'nullable|string|max:500',
        ]);

        $user = $request->user();
        $reporterName = $user?->name ?? 'Warga Pelapor';

        $words = preg_split('/\s+/', trim($reporterName));
        $initials = strtoupper(
            substr($words[0] ?? 'W', 0, 1) .
            substr($words[1] ?? ($words[0] ?? 'G'), 0, 1)
        );

        $level = (int) $validated['water_level_cm'];
        $severity = $level >= 60 ? 'critical' : ($level >= 40 ? 'warning' : 'normal');
        $isBlocked = strtolower($validated['road_access']) === 'terputus';

        $report = LaporanWarga::create([
            'user_id' => $user?->id,
            'initials' => $initials,
            'reporter_name' => $reporterName,
            'time_ago' => 'Baru saja',
            'location' => $validated['location'],
            'district' => $validated['district'],
            'water_level_cm' => $level,
            'severity' => $severity,
            'road_access' => $validated['road_access'],
            'is_road_blocked' => $isBlocked,
            'image_url' => $validated['image_url'] ?? null,
            'is_verified' => false,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Laporan banjir berhasil dikirim dan menunggu verifikasi Admin',
            'data' => $report,
        ], 201);
    }

    public function verify(Request $request, int $id): JsonResponse
    {
        $report = LaporanWarga::findOrFail($id);
        $report->update([
            'is_verified' => true,
            'verified_by' => $request->user()?->id,
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Laporan berhasil diverifikasi',
            'data' => $report->fresh(),
        ]);
    }

    public function destroy(int $id): JsonResponse
    {
        $report = LaporanWarga::findOrFail($id);
        $report->delete();

        return response()->json([
            'status' => 'success',
            'message' => 'Laporan ditolak dan dihapus',
        ]);
    }
}
