# دليل ربط واجهات المصادقة والتعريف مع Laravel 13 Sanctum (`/api/v1/auth/*`) — النسخة الموحّدة

> [!IMPORTANT]
> يوحّد هذا الدليل بين شاشات المصادقة في Flutter (`frontend/lib/ui/features/auth/`) وعقد `UserResource` + غلاف `ApiResponse` المنفّذ في فرع `backend`، مع حل تعارض تفعيل المالك والمهني الموثّق في [`UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md`](./UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md).

---

## 1. شاشات المصادقة في Flutter (`frontend/lib/ui/features/auth/`)

| الملف | الشاشة / الدور | السلوك المطلوب من الـ Backend |
| :--- | :--- | :--- |
| `views/auth_gateway_screen.dart` | **الشاشة `02`: بوابة الدخول** | الدخول بالبريد أو `Google` + قبول شروط الاستخدام والخصوصية (`terms_accepted: true`). |
| `views/email_auth_screen.dart` | **الشاشة `03`: الدخول / حساب جديد بالبريد + نسيت كلمة المرور** | التبديل بين `signIn` و`signUp` واستعادة كلمة المرور. |
| `views/usage_selection_screen.dart` | **الشاشة `04`: اختيار الاستخدام والهوية** | إدخال `full_name` ورقم الهاتف واختيار `seeking_service` (`owner`) أو `offering_services` (`provider`). |
| `view_models/auth_session_controller.dart` | **إدارة الجلسة والحالات** | حفظ التوكن وقراءة `user_id`, `full_name`, `system_role`, `account_status`, و`profile.verification_status` وتوجيه الزائر إلى `PendingAuthIntent`. |

---

## 2. الغلاف الموحّد وكائن `UserResource` الرسمي

تُعاد جميع الردود مغلّفة في **`ApiResponse`**:
```json
{
  "success": true,
  "message": "تم تسجيل الدخول بنجاح.",
  "data": {
    "token": "1|sanctum_token...",
    "token_type": "Bearer",
    "expires_at": "2027-01-11T09:00:00.000000Z",
    "user": {
      "user_id": 12,
      "full_name": "علي محمد داهم",
      "email": "ali.dahem@bunyan.ye",
      "phone": "+967771122334",
      "avatar_url": null,
      "system_role": "provider",
      "account_status": "active",
      "rejection_reason": null,
      "has_password": true,
      "has_profile": true,
      "profile": {
        "provider_id": 4,
        "location_id": 1,
        "business_name": "مكتب معمار اليمن",
        "category_code": "engineering",
        "provider_type": "engineering_office",
        "specialization": "تصميم وإشراف هندسي",
        "verification_status": "verified",
        "can_submit_bids": true,
        "average_rating": 4.9,
        "total_reviews": 12
      },
      "terms_accepted_at": "2026-12-10T10:00:00.000000Z",
      "created_at": "2026-12-10T10:00:00.000000Z"
    }
  },
  "meta": null
}
```

---

## 3. منطق الحساب عند الإنشاء واستكمال الاستخدام (حل التعارض)

1. **التسجيل (`POST /api/v1/auth/register`):**
   - الحقول المعتمدة في الـ Backend الحالي: `full_name`, `email`, `phone` (بصيغة `+96777xxxxxxx`), `password` (8+ أحرف), `terms_accepted: true`, `system_role` (`owner` افتراضي أو `provider`).
   - **قاعدة الحالة الموحّدة:**
     - إذا كان `system_role = 'owner'` ← يُنشأ الحساب بحالة **`account_status = 'active'`** فوراً بتوكن كامل الصلاحيات ليتمكن المالك من طلب الخدمات مباشرة.
     - إذا كان `system_role = 'provider'` ← يبدأ بحالة **`account_status = 'pending_approval'`** مع السماح له بإنشاء وتعبئة `service_providers` (`verification_status = 'draft'` ← `'pending_review'`) لكي تتمكن الإدارة من مراجعته واعتماده (تحويله إلى `active` + `verified` + `can_submit_bids = true`).
2. **تبديل/استكمال الاستخدام (`POST /api/v1/auth/complete-profile`):**
   - يحفظ اختيار المستخدم (`owner` / `provider`) أو ينشئ ملف `owners` (مع `identity_number NULLABLE`) أو مسودة `service_providers`.
3. **الدخول عبر Google (`POST /api/v1/auth/google`):**
   - يستقبل `{ "id_token": "..." }`؛ عند المستخدم الجديد يرجع `has_password: false` و`has_profile: false` لتفتح الواجهة خطوة إكمال الدور والهاتف (`UsageSelectionScreen`).
4. **استعادة الجلسة والخروج (`GET /api/v1/auth/me` و`POST /api/v1/auth/logout`):**
   - ترجع `GET /api/v1/auth/me` كائن `data.user` نفسه (داخل غلاف `ApiResponse`)، وتُلغي `POST /api/v1/auth/logout` التوكن الحالي.
5. **استعادة كلمة المرور والتحديث:**
   - `POST /api/v1/auth/forgot-password` (يرجع `200` دائماً)، `POST /api/v1/auth/reset-password`، و`PATCH /api/v1/auth/profile`.

---

## 4. أكواد الأخطاء القياسية (`ApiResponse`)

| كود HTTP | `error_code` | المعالجة في Flutter |
| :--- | :--- | :--- |
| `401` | `invalid_credentials` / `unauthenticated` | عرض رسالة خطأ تحت النموذج أو إعادة التوجيه لشاشة الدخول دون مسح المدخلات. |
| `403` | `account_suspended` / `account_rejected` | عرض سبب الإيقاف/الرفض القادم في `status_reason`. |
| `422` | `validation_error` | عرض أخطاء الحقول من `errors` أسفل الحقول المطابقة (`email`, `phone`, `password`). |
| `429` | `too_many_attempts` | إظهار رسالة انتظار مؤقتة بسبب Rate Limiting. |
