<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use GuzzleHttp\Psr7\Uri;
use GuzzleHttp\Psr7\UriResolver;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;

class CctvProxyController extends Controller
{
    private const TYPES = [
        'm3u8' => 'application/vnd.apple.mpegurl',
        'ts' => 'video/mp2t',
        'm4s' => 'video/iso.segment',
        'mp4' => 'video/mp4',
        'aac' => 'audio/aac',
        'key' => 'application/octet-stream',
    ];

    public static function isAllowedUrl(mixed $url): bool
    {
        if (!is_string($url) || !filter_var($url, FILTER_VALIDATE_URL)) {
            return false;
        }
        $parts = parse_url($url);
        if ($parts === false) {
            return false;
        }
        $path = $parts['path'] ?? '';
        return strtolower($parts['scheme'] ?? '') === 'https'
            && strtolower($parts['host'] ?? '') === 'pelindung.bandung.go.id'
            && ($parts['port'] ?? null) === 3443
            && !isset($parts['user'], $parts['pass'])
            && !array_key_exists('user', $parts)
            && !array_key_exists('pass', $parts)
            && !array_key_exists('fragment', $parts)
            && preg_match('#^/video/HIKSVISION/[A-Za-z0-9._/-]+$#D', $path) === 1
            && !preg_match('#(?:^|/)\.{1,2}(?:/|$)#', $path)
            && isset(self::TYPES[strtolower(pathinfo($path, PATHINFO_EXTENSION))]);
    }

    public function stream(Request $request)
    {
        $target = $request->query('url');
        if (!self::isAllowedUrl($target)) {
            return response()->json(['message' => 'URL CCTV tidak diizinkan'], 403);
        }

        $type = strtolower(pathinfo((string) parse_url($target, PHP_URL_PATH), PATHINFO_EXTENSION));
        try {
            // Jangan menonaktifkan TLS atau mengikuti redirect ke host lain.
            $upstream = Http::connectTimeout(5)->timeout(10)
                ->withOptions(['allow_redirects' => false])
                ->get($target);
            if (!$upstream->successful()) {
                return response()->json(['message' => 'CCTV tidak tersedia'], 502);
            }
            $body = $upstream->body();

            if ($type === 'm3u8') {
                if (!str_starts_with(ltrim($body), '#EXTM3U')) {
                    return response()->json(['message' => 'Playlist CCTV tidak valid'], 502);
                }
                $base = new Uri($target);
                $endpoint = url('/api/cctv/stream');
                $rewrite = static function (string $value) use ($base, $endpoint): string {
                    $absolute = (string) UriResolver::resolve($base, new Uri($value));
                    if (!self::isAllowedUrl($absolute)) {
                        throw new \UnexpectedValueException('Stream di luar daftar izin');
                    }
                    return $endpoint . '?url=' . rawurlencode($absolute);
                };

                $lines = preg_split('/\r\n|\n|\r/', $body);
                foreach ($lines as &$line) {
                    $trimmed = trim($line);
                    if ($trimmed === '') {
                        continue;
                    }
                    if (str_starts_with($trimmed, '#')) {
                        $line = preg_replace_callback('/\bURI="([^"]+)"/', static function (array $match) use ($rewrite) {
                            return 'URI="' . $rewrite($match[1]) . '"';
                        }, $line);
                    } else {
                        $line = $rewrite($trimmed);
                    }
                }
                unset($line);
                $body = implode("\n", $lines);
            }

            return response($body, 200)
                ->header('Content-Type', self::TYPES[$type])
                ->header('Cache-Control', 'no-store')
                ->header('X-Content-Type-Options', 'nosniff')
                ->header('Access-Control-Allow-Origin', '*');
        } catch (\Throwable $e) {
            return response()->json(['message' => 'Sambungan CCTV gagal'], 502);
        }
    }
}
