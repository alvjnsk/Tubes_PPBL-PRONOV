<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Penanganan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class PenangananController extends Controller
{
    public function index(): JsonResponse
    {
        $items = Penanganan::orderBy('id')->get();
        $criticalCount = $items->where('status_label', 'KRITIS')->count();

        return response()->json([
            'status' => 'success',
            'data' => [
                'sector_name' => 'Sektor Citarum, Bandung',
                'critical_points_count' => $criticalCount + 2,
                'critical_points_subtitle' => 'Perlu respon segera',
                'field_teams_count' => $items->count() + 4,
                'field_teams_subtitle' => 'Regu aktif di lokasi',
                'priority_count' => $criticalCount + 1,
                'has_unread_notification' => true,
                'active_items' => $items,
                'standby_team' => [
                    'team_title' => 'Tim Alfa-1 (SAR) & Bravo-2',
                    'radio_channel' => 'Radio Ch-04',
                    'channel_status' => 'Saluran Terbuka',
                ],
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'laporan_id' => 'required|integer|min:1',
            'location' => 'required|string|max:255',
            'title' => 'required|string|max:255',
            'team_code' => 'required|string|max:10',
            'team_name' => 'required|string|max:100',
            'is_critical' => 'required|boolean',
        ]);

        DB::transaction(function () use ($validated) {
            $report = DB::table('ew_reports')->where('id', $validated['laporan_id'])
                ->lockForUpdate()->first();
            if (!$report || $report->status !== 'Terverifikasi') {
                throw ValidationException::withMessages([
                    'laporan_id' => 'Laporan harus ada dan berstatus Terverifikasi.',
                ]);
            }
            Penanganan::create([
                'ew_report_id' => $report->id,
                'status_label' => $validated['is_critical'] ? 'KRITIS' : 'AKTIF',
                'location' => $validated['location'],
                'title' => $validated['title'],
                'progress_percent' => 15,
                'team_code' => $validated['team_code'],
                'team_name' => $validated['team_name'],
                'team_status_note' => 'Baru Ditugaskan',
            ]);
        });

        return $this->index();
    }
}