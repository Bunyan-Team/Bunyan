<?php

use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\AccessDeniedHttpException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        //
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );

        $isApiRequest = fn (Request $request): bool => $request->is('api/*') || $request->expectsJson();

        $errorEnvelope = static fn (
            string $message,
            string $errorCode,
            int $status,
            mixed $errors = null,
            array $headers = [],
        ) => response()->json([
            'success' => false,
            'message' => $message,
            'error_code' => $errorCode,
            'errors' => $errors,
        ], $status, $headers);

        $exceptions->render(function (ValidationException $e, Request $request) use ($isApiRequest, $errorEnvelope) {
            if (! $isApiRequest($request)) {
                return null;
            }

            return $errorEnvelope(
                message: 'يرجى التحقق من البيانات المدخلة.',
                errorCode: 'validation_error',
                status: 422,
                errors: $e->errors(),
            );
        });

        $exceptions->render(function (AuthenticationException $e, Request $request) use ($isApiRequest, $errorEnvelope) {
            if (! $isApiRequest($request)) {
                return null;
            }

            return $errorEnvelope(
                message: 'غير مصرح بالوصول. يرجى تسجيل الدخول أولاً.',
                errorCode: 'unauthenticated',
                status: 401,
            );
        });

        $exceptions->render(function (AuthorizationException|AccessDeniedHttpException $e, Request $request) use ($isApiRequest, $errorEnvelope) {
            if (! $isApiRequest($request)) {
                return null;
            }

            return $errorEnvelope(
                message: $e->getMessage() ?: 'ليس لديك صلاحية تنفيذ هذا الإجراء.',
                errorCode: 'forbidden',
                status: 403,
            );
        });

        $exceptions->render(function (ModelNotFoundException|NotFoundHttpException $e, Request $request) use ($isApiRequest, $errorEnvelope) {
            if (! $isApiRequest($request)) {
                return null;
            }

            return $errorEnvelope(
                message: 'المورد أو المسار المطلوب غير موجود.',
                errorCode: 'not_found',
                status: 404,
            );
        });

        $exceptions->render(function (ThrottleRequestsException $e, Request $request) use ($isApiRequest, $errorEnvelope) {
            if (! $isApiRequest($request)) {
                return null;
            }

            return $errorEnvelope(
                message: 'تم تجاوز الحد المسموح للمحاولات. يرجى الانتظار قليلاً ثم المحاولة.',
                errorCode: 'too_many_attempts',
                status: 429,
                headers: $e->getHeaders(),
            );
        });

        $exceptions->render(function (HttpExceptionInterface $e, Request $request) use ($isApiRequest, $errorEnvelope) {
            if (! $isApiRequest($request)) {
                return null;
            }

            $status = $e->getStatusCode();
            $code = match ($status) {
                401 => 'unauthenticated',
                403 => 'forbidden',
                404 => 'not_found',
                422 => 'validation_error',
                429 => 'too_many_attempts',
                default => 'http_error',
            };

            return $errorEnvelope(
                message: $e->getMessage() ?: 'حدث خطأ أثناء معالجة الطلب.',
                errorCode: $code,
                status: $status,
                headers: $e->getHeaders(),
            );
        });

        $exceptions->render(function (Throwable $e, Request $request) use ($isApiRequest, $errorEnvelope) {
            if (! $isApiRequest($request)) {
                return null;
            }

            return $errorEnvelope(
                message: config('app.debug')
                    ? ($e->getMessage() ?: 'حدث خطأ غير متوقع في الخادم.')
                    : 'حدث خطأ غير متوقع في الخادم. يرجى المحاولة لاحقاً.',
                errorCode: 'server_error',
                status: 500,
            );
        });
    })->create();
