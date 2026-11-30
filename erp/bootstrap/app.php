<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // En la nube el ERP queda detrás de un proxy que atiende el HTTPS.
        // Se confía en sus cabeceras para que los enlaces salgan con https.
        $middleware->trustProxies(at: '*');

        // Quien no inició sesión va al login; quien ya la inició, al panel.
        $middleware->redirectGuestsTo('/login');
        $middleware->redirectUsersTo('/panel');

        // Permisos del panel según el rol (ver app/Http/Middleware/VerificarRol.php).
        $middleware->alias(['rol' => \App\Http\Middleware\VerificarRol::class]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        //
    })->create();
