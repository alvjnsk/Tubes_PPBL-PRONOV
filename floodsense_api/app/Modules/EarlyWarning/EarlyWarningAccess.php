<?php
namespace App\Modules\EarlyWarning;

use Closure;
use Illuminate\Http\Request;

class EarlyWarningAccess
{
    public function handle(Request $request, Closure $next)
    {
        abort_unless(in_array($request->user()?->role, ['warga', 'admin'], true), 403,
            'Modul Informasi dan Peringatan Dini hanya untuk Warga dan Admin BPBD.');
        return $next($request);
    }
}
