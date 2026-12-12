<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\PersonalAccessToken;

class AuthController extends Controller
{
    public function register(Request $request): JsonResponse
    {
        $this->normalizeEmail($request);
        $request->merge(['full_name' => $request->input('full_name', $request->input('name'))]);

        $data = $request->validate([
            'full_name' => ['required', 'string', 'min:3', 'max:150', 'not_regex:/\x00/'],
            'email' => ['bail', 'required', 'string', 'max:255', 'email', 'regex:/\A[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\z/i', Rule::unique('users', 'email')],
            'phone' => ['bail', 'required', 'string', 'regex:/\A\+?[0-9]{7,20}\z/', Rule::unique('users', 'phone')],
            'password' => ['bail', 'required', 'string', 'min:8', 'regex:/\A[^\x00]{1,72}\z/'],
            'terms_accepted' => ['required', 'accepted'],
            'system_role' => ['sometimes', 'required', 'string', Rule::in(['owner', 'provider'])],
        ], [
            'password.regex' => 'كلمة المرور يجب أن تكون ضمن 72 بايت وألا تحتوي على محرف صفري.',
            'email.unique' => 'هذا البريد الإلكتروني مستخدم بالفعل.',
            'phone.unique' => 'رقم الهاتف مستخدم بالفعل.',
        ]);

        try {
            return DB::transaction(function () use ($data) {
                $user = User::create([
                    'full_name' => $data['full_name'],
                    'email' => $data['email'],
                    'phone' => $data['phone'],
                    'password_hash' => $data['password'],
                    'system_role' => $data['system_role'] ?? 'owner',
                    'account_status' => 'pending_approval',
                    'terms_accepted_at' => now(),
                ]);

                return $this->sessionResponse($user, 'تم إنشاء الحساب بنجاح وهو بانتظار اعتماد الإدارة.', 201);
            });
        } catch (UniqueConstraintViolationException $exception) {
            // The database also enforces uniqueness when two requests arrive together.
            $detail = $exception->errorInfo[2] ?? '';
            $errors = match (true) {
                str_contains($detail, '"idx_users_email_lower"') => ['email' => 'هذا البريد الإلكتروني مستخدم بالفعل.'],
                str_contains($detail, '"users_phone_key"') => ['phone' => 'رقم الهاتف مستخدم بالفعل.'],
                default => throw $exception,
            };

            throw ValidationException::withMessages($errors);
        }
    }

    public function login(Request $request): JsonResponse
    {
        $this->normalizeEmail($request);
        $data = $request->validate([
            'email' => ['bail', 'required', 'string', 'max:255', 'email'],
            'password' => ['bail', 'required', 'string', 'max:128', 'regex:/\A[^\x00]+\z/'],
        ]);

        return DB::transaction(function () use ($data) {
            $user = User::where('email', $data['email'])->lockForUpdate()->first();
            $passwordHash = $user?->getAuthPassword();

            if ($passwordHash === null || ! Hash::check($data['password'], $passwordHash)) {
                return $this->errorResponse(
                    message: 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
                    errorCode: 'invalid_credentials',
                    status: 401,
                );
            }

            if ($blocked = $this->blockedAccountResponse($user)) {
                return $blocked;
            }

            $user->update(['last_login_at' => now()]);

            return $this->sessionResponse($user, 'تم تسجيل الدخول بنجاح.');
        });
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user();

        if ($blocked = $this->blockedAccountResponse($user)) {
            return $blocked;
        }

        abort_unless($user->tokenCan('account:read'), 403);

        return $this->successResponse(
            data: ['user' => new UserResource($user)],
            message: 'تم جلب بيانات الحساب بنجاح.',
            status: 200,
            headers: ['Cache-Control' => 'no-store'],
        );
    }

    public function logout(Request $request): JsonResponse
    {
        $token = $request->user()->currentAccessToken();
        abort_unless($token instanceof PersonalAccessToken, 401);

        $token->delete();

        return $this->successResponse(
            data: null,
            message: 'تم تسجيل الخروج بنجاح.',
        );
    }

    private function normalizeEmail(Request $request): void
    {
        $email = $request->input('email');

        if (is_string($email)) {
            $request->merge(['email' => strtolower(trim($email))]);
        }
    }

    private function blockedAccountResponse(User $user): ?JsonResponse
    {
        return match ($user->account_status) {
            'suspended' => $this->errorResponse(
                message: 'تم تعليق هذا الحساب.',
                errorCode: 'account_suspended',
                status: 403,
                extra: ['suspended_reason' => $user->status_reason],
            ),
            'rejected' => $this->errorResponse(
                message: 'لم توافق الإدارة على هذا الحساب.',
                errorCode: 'account_rejected',
                status: 403,
                extra: ['rejection_reason' => $user->status_reason],
            ),
            default => null,
        };
    }

    private function sessionResponse(User $user, string $message, int $status = 200): JsonResponse
    {
        $expiresAt = now()->addDays(30);
        $abilities = $user->account_status === 'active' ? ['*'] : ['account:read'];
        $token = $user->createToken('bunyan-flutter', $abilities, $expiresAt);

        return $this->successResponse(
            data: [
                'token' => $token->plainTextToken,
                'token_type' => 'Bearer',
                'expires_at' => $expiresAt->toISOString(),
                'user' => new UserResource($user),
            ],
            message: $message,
            status: $status,
            headers: ['Cache-Control' => 'no-store'],
        );
    }
}
