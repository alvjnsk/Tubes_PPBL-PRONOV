<?php
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(web: __DIR__.'/../routes/web.php', api: __DIR__.'/../routes/api.php', commands: __DIR__.'/../routes/console.php', health: '/up')
    ->withCommands([\App\Modules\Assistance\ProsesPenugasanCommand::class])
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias(['role' => \App\Http\Middleware\EnsureRole::class]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(fn ($request, $e) => $request->is('api/*') || $request->expectsJson());
        // Format 401 untuk rute modul bantuan (permintaan, penugasan, relawan); rute auth tetap seperti semula.
        $exceptions->render(fn (\Illuminate\Auth\AuthenticationException $e, $request) => $request->is('api/permintaan*', 'api/penugasan*', 'api/relawan*')
            ? response()->json(['success' => false, 'message' => 'Sesi berakhir. Silakan masuk lagi.'], 401)
            : null);
    })->create();
