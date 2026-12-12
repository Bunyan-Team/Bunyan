<?php

namespace App\Traits;

use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Http\JsonResponse;

trait ApiResponse
{
    /**
     * استجابة نجاح موحّدة (200 / 201).
     */
    protected function successResponse(
        mixed $data = null,
        string $message = 'تمت العملية بنجاح.',
        int $status = 200,
        mixed $meta = null,
        array $headers = [],
    ): JsonResponse {
        return response()->json([
            'success' => true,
            'message' => $message,
            'data' => $data,
            'meta' => $meta,
        ], $status, $headers);
    }

    /**
     * استجابة قوائم مرقّمة موحّدة (Pagination).
     */
    protected function paginatedResponse(
        LengthAwarePaginator $paginator,
        mixed $items = null,
        string $message = 'تم جلب البيانات بنجاح.',
        int $status = 200,
    ): JsonResponse {
        return $this->successResponse(
            data: $items ?? $paginator->items(),
            message: $message,
            status: $status,
            meta: [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
            ],
        );
    }

    /**
     * استجابة خطأ موحّدة (401, 403, 404, 422, 429, 500).
     */
    protected function errorResponse(
        string $message,
        string $errorCode = 'error',
        int $status = 400,
        mixed $errors = null,
        array $extra = [],
        array $headers = [],
    ): JsonResponse {
        return response()->json(array_merge([
            'success' => false,
            'message' => $message,
            'error_code' => $errorCode,
            'errors' => $errors,
        ], $extra), $status, $headers);
    }
}
