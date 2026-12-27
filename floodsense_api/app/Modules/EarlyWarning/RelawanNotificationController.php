<?php

namespace App\Modules\EarlyWarning;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/** Peringatan wilayah relawan; tidak membuka akses API laporan warga. */
class RelawanNotificationController
{
    public function index(Request $request, EarlyWarningController $alerts)
    {
        abort_unless($request->user()?->role === 'relawan', 403);
        $region = trim((string) $request->user()->region);
        if ($region === '') {
            return response()->json(['alerts' => []]);
        }
        $result = $alerts->alerts($request);
        $items = collect($result['alerts'])->filter(
            fn ($alert) => ($alert->personal ?? false) === true
                && (string) $alert->region === $region
        )->values();
        return response()->json(['alerts' => $items]);
    }

    public function read(Request $request, int $id, EarlyWarningController $alerts)
    {
        abort_unless($request->user()?->role === 'relawan', 403);
        $region = trim((string) $request->user()->region);
        abort_if($region === '', 404);
        $exists = DB::table('ew_alerts')->where('id', $id)
            ->where('region', $region)->exists();
        abort_unless($exists, 404);
        return $alerts->readAlert($request, $id);
    }
}
