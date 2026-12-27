<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\FloodMonitoring;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PantauController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $lokasi = $request->query('lokasi', 'Kab. Bandung, Bojongsoang');
        $data = FloodMonitoring::where('location_name', $lokasi)->first()
            ?? FloodMonitoring::where('location_name', 'like', '%' . $lokasi . '%')->first();

        if ($data) {
            $defaultStream = 'https://pelindung.bandung.go.id:3443/video/HIKSVISION/Terbuahbatu.m3u8';
            $rawUrl = trim((string) $data->cctv_image_url);

            // Gunakan stream yang diizinkan; label kamera contoh jika memakai fallback.
            if (!CctvProxyController::isAllowedUrl($rawUrl)
                || strtolower(pathinfo((string) parse_url($rawUrl, PHP_URL_PATH), PATHINFO_EXTENSION)) !== 'm3u8') {
                $rawUrl = $defaultStream;
                $data->cctv_location = 'Kamera contoh Bandung (Terbuahbatu)';
            }
            $data->cctv_image_url = url('/api/cctv/stream') . '?url=' . rawurlencode($rawUrl);
        }

        return response()->json([
            'status' => 'success',
            'data' => $data,
        ]);
    }

    public function kirimPeringatan(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'location_name' => 'required|string|max:255',
        ]);

        return response()->json([
            'status' => 'success',
            'message' => 'Simulasi permintaan peringatan untuk ' . $validated['location_name'] . '; belum dikirim ke warga',
        ]);
    }
}
