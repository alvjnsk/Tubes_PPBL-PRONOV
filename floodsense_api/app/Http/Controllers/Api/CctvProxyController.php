<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;

class CctvProxyController extends Controller
{
    public function stream(Request $request)
    {
        $targetUrl = $request->query('url');

        if (!$targetUrl || !filter_var($targetUrl, FILTER_VALIDATE_URL)) {
            return response()->json(['message' => 'URL stream tidak valid'], 400);
        }

        // Validasi domain agar endpoint hanya meneruskan stream resmi Kota Bandung
        $host = parse_url($targetUrl, PHP_URL_HOST);
        if (!str_ends_with($host, 'bandung.go.id')) {
            return response()->json(['message' => 'Domain CCTV tidak diizinkan'], 403);
        }

        $response = Http::withoutVerifying()
            ->timeout(10)
            ->get($targetUrl);

        if (!$response->successful()) {
            return response()->json(['message' => 'Gagal mengambil stream CCTV'], 502);
        }

        $body = $response->body();

        // Jika file berupa playlist .m3u8, arahkan ulang seluruh baris segmen .ts ke proxy ini
        if (str_contains($targetUrl, '.m3u8')) {
            $baseUrl = substr($targetUrl, 0, strrpos($targetUrl, '/') + 1);
            $proxyEndpoint = url('/api/cctv/stream');
            $lines = explode("\n", $body);

            $rewritten = array_map(function ($line) use ($baseUrl, $proxyEndpoint) {
                $trimmed = trim($line);
                if ($trimmed === '' || str_starts_with($trimmed, '#')) {
                    return $line;
                }

                $segmentUrl = str_starts_with($trimmed, 'http')
                    ? $trimmed
                    : $baseUrl . $trimmed;

                return $proxyEndpoint . '?url=' . urlencode($segmentUrl);
            }, $lines);

            return response(implode("\n", $rewritten), 200)
                ->header('Content-Type', 'application/vnd.apple.mpegurl')
                ->header('Access-Control-Allow-Origin', '*');
        }

        // Jika file berupa potongan video (.ts)
        return response($body, 200)
            ->header('Content-Type', 'video/mp2t')
            ->header('Access-Control-Allow-Origin', '*');
    }
}