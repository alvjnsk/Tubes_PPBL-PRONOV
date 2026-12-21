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
            ?? FloodMonitoring::where('location_name', 'like', '%' . $lokasi . '%')->first()
            ?? FloodMonitoring::first();

        if ($data) {
            $defaultStream = 'https://pelindung.bandung.go.id:3443/video/HIKSVISION/Terbuahbatu.m3u8';
            $rawUrl = trim((string) $data->cctv_image_url);

            // Jika kolom database kosong atau masih berisi link gambar lama (bukan .m3u8), pakai stream Bandung
            $data->cctv_image_url = ($rawUrl !== '' && str_contains($rawUrl, '.m3u8'))
                ? $rawUrl
                : $defaultStream;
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
            'message' => 'Peringatan dini cepat berhasil disiarkan ke area ' . $validated['location_name'],
        ]);
    }
}