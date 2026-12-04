# دليل ربط واجهات تسجيل الدخول وإنشاء الحساب مع Laravel Sanctum (`/api/v1/auth/*`)

هذا الدليل موجّه لمطوّر الخلفية (**محمد إسماعيل — `@engmalsayedit-rgb`** على الفرع `backend`) لربط واجهات المصادقة والتعريف المرفوعة في فرع `frontend` مباشرة مع **Laravel + Sanctum + PostgreSQL**.

---

## 1. ملفات واجهات المصادقة المرفوعة في فرع `frontend`

جميع شاشات وإدارة حالة المصادقة مكتملة ومفحوصة داخل المجلد [`frontend/lib/ui/features/auth/`](../frontend/lib/ui/features/auth/):

| الملف (في فرع `frontend`) | الشاشة / الدور | ما يحتاج أن يعرفه الـ Backend |
| :--- | :--- | :--- |
| [`frontend/lib/ui/features/auth/views/auth_gateway_screen.dart`](../frontend/lib/ui/features/auth/views/auth_gateway_screen.dart) | **الشاشة `02`: بوابة الدخول والمتابعة** | نقطة الدخول الموحّدة: **المتابعة بالبريد الإلكتروني** أو **المتابعة باستخدام Google** + شروط الاستخدام وسياسة الخصوصية. |
| [`frontend/lib/ui/features/auth/views/email_auth_screen.dart`](../frontend/lib/ui/features/auth/views/email_auth_screen.dart) | **الشاشة `03`: الدخول / إنشاء حساب بالبريد + نسيت كلمة المرور** | تبدّل بسلاسة بين `signIn` و`signUp`. في التسجيل تطلب `email` و`password` فقط (دون حقل تأكيد كلمة مرور ودون موقع جغرافي)، وتضم نافذة استعادة كلمة المرور. |
| [`frontend/lib/ui/features/auth/views/usage_selection_screen.dart`](../frontend/lib/ui/features/auth/views/usage_selection_screen.dart) | **الشاشة `04`: التعريف واختيار الاستخدام** | تظهر **مرة واحدة فقط** للحساب الجديد (بريد أو Google) لإدخال `full_name` واختيار `seeking_service` («أبحث عن خدمة») أو `offering_services` («أقدّم خدمات»). |
| [`frontend/lib/ui/features/auth/view_models/email_auth_view_model.dart`](../frontend/lib/ui/features/auth/view_models/email_auth_view_model.dart) | **قواعد التحقق وحالات الخطأ في الشاشة `03`** | صيغة البريد، طول كلمة المرور (`8+` عند الإنشاء، `6+` عند الدخول)، والتمييز بين خطأ البيانات والشبكة مع حفظ ما كتبه المستخدم. |
| [`frontend/lib/ui/features/auth/view_models/auth_session_controller.dart`](../frontend/lib/ui/features/auth/view_models/auth_session_controller.dart) | **وحدة إدارة الجلسة (`Session State`)** | تخزّن التوكن/الحساب وحقول التواصل (`countryCode = +967`, `phoneNumber`) وحالات الملف المهني (`none`, `incomplete`, `underReview`, `needsCompletion`, `verified`) وتعيد توجيه الزائر لوجهته المحفوظة (`PendingAuthIntent`). |

---

## 2. تدفق رحلة المصادقة خطوة بخطوة (`Auth & Onboarding Flow`)

```mermaid
flowchart TD
    A["02 AuthGatewayScreen<br/>(بوابة الدخول)"] -->|"المتابعة بالبريد الإلكتروني"| B["03 EmailAuthScreen"]
    A -->|"المتابعة باستخدام Google"| G["POST /api/v1/auth/google<br/>(id_token)"]

    B -->|"حساب قائم (signIn)"| L["POST /api/v1/auth/login"]
    L -->|"200 OK + token"| HOME["الدخول للتطبيق أو الوجهة المحفوظة"]

    B -->|"حساب جديد (signUp)<br/>email + password فقط"| R["POST /api/v1/auth/register<br/>(201 + token, onboarding_completed=false)"]
    R --> U["04 UsageSelectionScreen<br/>(full_name + usage_choice)"]

    G -->|"onboarding_completed = true"| HOME
    G -->|"onboarding_completed = false"| U

    U -->|"POST /api/v1/auth/complete-onboarding"| O{"نوع الاستخدام؟"}
    O -->|"seeking_service<br/>(أبحث عن خدمة)"| HOME
    O -->|"offering_services<br/>(أقدّم خدمات)"| PRO["ProProfileSetupScreen<br/>(pro_state = incomplete + تفعيل تبويب أعمالي)"]

    B -->|"نسيت كلمة المرور؟"| F["POST /api/v1/auth/forgot-password"]
```

### تفاصيل المسارات الخمسة:
1. **حساب قائم (تسجيل الدخول بالبريد):**
   - تستدعي الواجهة `POST /api/v1/auth/login` بـ `{ email, password }`.
   - يرجع الخادم `Sanctum Bearer Token` + كائن `user` (يتضمن `pro_state` وحالة الحساب).
   - إذا كان `onboarding_completed == false` ولم يكمل المستخدم الشاشة `04` سابقاً، تفتح له الواجهة `UsageSelectionScreen` قبل المتابعة.
2. **مستخدم جديد بالبريد الإلكتروني (مرحلتان متتاليتان بدون تعقيد):**
   - **المرحلة 1 (`EmailAuthScreen` — `signUp`):** يدخل المستخدم `email` و`password` (8 أحرف/أرقام على الأقل) وتستدعي الواجهة `POST /api/v1/auth/register`. ينشئ Laravel السجل مبدئياً بحالة `onboarding_completed = false` ويُرجع `201 Created` مع `token`.
   - **المرحلة 2 (`UsageSelectionScreen`):** يدخل المستخدم `full_name` (حرفان فأكثر) ويختار `usage_choice`:
     - `seeking_service` («أبحث عن خدمة» — مالك مشروع): يحدّث `onboarding_completed = true` وتبقى `pro_state = none`.
     - `offering_services` («أقدّم خدمات» — مهني): يحدّث `onboarding_completed = true` وينشئ سجلاً أولياً في `pro_profiles` بحالة `incomplete` (مطابقاً لـ `draft` في قاعدة البيانات) لتنتقل الواجهة فوراً إلى `ProProfileSetupScreen` ويظهر تبويب **«أعمالي»**.
3. **المتابعة عبر Google (`AuthGatewayScreen`):**
   - تستدعي الواجهة `POST /api/v1/auth/google` وتُرسل `{ "id_token": "..." }` (تحقق من التوكن على الخادم عبر Google Client أو Socialite/TokenInfo).
   - إذا كان `onboarding_completed = true` ← يدخل المستخدم مباشرة للتطبيق.
   - إذا كان مستخدماً جديداً (`onboarding_completed = false`) ← تُمرّر الواجهة `initialFullName` القادم من Google إلى `UsageSelectionScreen` لاختيار استخدامه في بُنيان.
4. **استعادة كلمة المرور (`_ForgotPasswordSheet`):**
   - تستدعي الواجهة `POST /api/v1/auth/forgot-password` بـ `{ "email": "..." }`.
   - يُرجع الخادم دائماً `200 OK` بنفس الرسالة الموحّدة لمنع كشف هل البريد مسجّل أم لا (`User Enumeration Protection`).
   - يتبعه مسار إعادة التعيين `POST /api/v1/auth/reset-password` عند فتح رابط/رمز الاستعادة.
5. **إدارة الجلسة والبيانات الأساسية:**
   - `GET /api/v1/auth/me`: استعادة الجلسة عند تشغيل التطبيق والتحقق من `account_status` و`pro_state` وملاحظة اعتماد الإدارة (`admin_review_note`).
   - `PATCH /api/v1/auth/profile`: تحديث `full_name`, `country_code` (الافتراضي `+967`), `phone_number`.
   - `POST /api/v1/auth/logout`: حذف `currentAccessToken()` في Sanctum.

---

## 3. هيكل جدول `users` وعلاقته بـ `pro_profiles`

> **ملاحظة توافق مع [`DATABASE_SCHEMA_PLAN.md`](./DATABASE_SCHEMA_PLAN.md):** تدعم الواجهة الحقول التالية بدقة، وفي حال اعتماد مسمّى `full_name` / `phone` / `system_role` في جدول PostgreSQL، يقوم الـ `AuthUserResource` في Laravel بإرجاع مفاتيح الـ JSON الموحّدة أدناه دون أي تعارض:

| العمود في `users` | النوع والقيود | الملاحظة والتوافق |
| :--- | :--- | :--- |
| `id` | `BIGSERIAL PK` | المعرّف الداخلي للمستخدم. |
| `name` (أو `full_name`) | `VARCHAR(150) NULLABLE` | يكون `NULL` لحظة `register` بالبريد، ويُفرض إدخاله (`min:2`) في `complete-onboarding`. |
| `email` | `VARCHAR(190) UNIQUE NOT NULL` | يُحوّل إلى أحرف صغيرة (`strtolower(trim($email))`) قبل التحقق والتخزين. |
| `password` | `VARCHAR(255) NULLABLE` | مشفّر بـ `Hash::make`، ويكون `NULL` للمسجلين عبر Google فقط. |
| `google_id` | `VARCHAR(128) UNIQUE NULLABLE` | معرّف حساب Google الموثّق من `id_token`. |
| `country_code` | `VARCHAR(8) DEFAULT '+967'` | رمز الدولة المعزول اتجاهه (`LTR`)، والافتراضي لليمن `+967`. |
| `phone_number` | `VARCHAR(24) NULLABLE` | رقم الجوال بدون رمز الدولة، ويُكمل لاحقاً من الملف الشخصي أو إعداد المهني. |
| `onboarding_completed` | `BOOLEAN DEFAULT FALSE` | يصبح `TRUE` فقط بعد إتمام الشاشة `04` (`complete-onboarding`). |
| `role` (أو `system_role`) | `VARCHAR(20) DEFAULT 'member'` | القيم: `member` أو `admin` (للوحة الإدارة بـ Flutter Web). |
| `account_status` | `VARCHAR(20) DEFAULT 'active'` | القيم: `active` أو `suspended`. يُمنع الحساب المعلّق (`403`) من الدخول أو إنشاء الطلبات/العروض. |
| `suspended_reason` | `TEXT NULLABLE` | سبب التعليق الذي يظهر للمستخدم في رسالة `403`. |
| `timestamps` | `created_at`, `updated_at` | أوقات الإنشاء والتحديث. |

**العلاقة مع `pro_profiles`:**
- علاقة `users 1 ── 0..1 pro_profiles` (`UNIQUE(user_id)`).
- قيم `pro_state` في استجابة الـ API تطابق تماماً enum `ProProfileState` في [`auth_session_controller.dart`](../frontend/lib/ui/features/auth/view_models/auth_session_controller.dart):
  - `none` (لم يختر استخدام المهني / مالك فقط)
  - `incomplete` (مسودة لم تُرسل لاعتماد الإدارة بعد — تقابل `draft` في الجدول)
  - `underReview` (بانتظار مراجعة الإدارة — تقابل `pending_review` في الجدول)
  - `needsCompletion` (أُرجع من الإدارة مع `admin_review_note` — تقابل `needs_completion`)
  - `verified` (حصل على اعتماد الإدارة وتظهر له الفرص في تبويب «أعمالي»)

---

## 4. عقود الـ JSON القياسية (`Request / Response / Status Codes`)

> **الترويسات المطلوبة في كل الطلبات:**
> - `Accept: application/json`
> - `Content-Type: application/json`
> - `Authorization: Bearer <sanctum_token>` (للمسارات المحمية)

### كائن المستخدم الموحّد في الاستجابات (`user`)
يُعاد هذا الهيكل نفسه في `register` و`login` و`complete-onboarding` و`google` و`me` و`profile`:

```json
{
  "id": 12,
  "full_name": "علي محمد داهم",
  "email": "ali.dahem@gmail.com",
  "country_code": "+967",
  "phone_number": "771122334",
  "onboarding_completed": true,
  "role": "member",
  "account_status": "active",
  "pro_state": "none",
  "admin_review_note": null,
  "linked_directory_pro_id": null
}
```

### 4.1 تسجيل حساب جديد بالبريد (`POST /api/v1/auth/register`)
- **الحالة عند النجاح:** `201 Created`
- **التحقق في Laravel (`FormRequest`):** `email` (`required|email|unique:users,email`)، `password` (`required|string|min:8`)

```json
// Request
{
  "email": "user@bunyan.ye",
  "password": "MyStrongPassword1"
}

// Response (201 Created)
{
  "token": "1|laravel_sanctum_token_example...",
  "user": {
    "id": 15,
    "full_name": null,
    "email": "user@bunyan.ye",
    "country_code": "+967",
    "phone_number": null,
    "onboarding_completed": false,
    "role": "member",
    "account_status": "active",
    "pro_state": "none",
    "admin_review_note": null,
    "linked_directory_pro_id": null
  }
}
```

### 4.2 إتمام التعريف واختيار الاستخدام (`POST /api/v1/auth/complete-onboarding`) — محمي بـ `auth:sanctum`
- **الحالة عند النجاح:** `200 OK`
- **التحقق في Laravel:** `full_name` (`required|string|min:2|max:150`)، `usage_choice` (`required|in:seeking_service,offering_services`)

```json
// Request (مثال لاختيار مقدم خدمات / مهني)
{
  "full_name": "علي محمد داهم",
  "usage_choice": "offering_services"
}

// Response (200 OK)
{
  "user": {
    "id": 15,
    "full_name": "علي محمد داهم",
    "email": "user@bunyan.ye",
    "country_code": "+967",
    "phone_number": null,
    "onboarding_completed": true,
    "role": "member",
    "account_status": "active",
    "pro_state": "incomplete",
    "admin_review_note": null,
    "linked_directory_pro_id": null
  }
}
```

### 4.3 تسجيل الدخول بالبريد (`POST /api/v1/auth/login`)
- **الحالة عند النجاح:** `200 OK`
- **التحقق في Laravel:** `email` (`required|email`)، `password` (`required|string|min:6`)

```json
// Request
{
  "email": "mimar@bunyan.ye",
  "password": "Password123"
}

// Response (200 OK)
{
  "token": "2|laravel_sanctum_token_example...",
  "user": {
    "id": 1,
    "full_name": "مكتب معمار اليمن للاستشارات الهندسية",
    "email": "mimar@bunyan.ye",
    "country_code": "+967",
    "phone_number": "771122334",
    "onboarding_completed": true,
    "role": "member",
    "account_status": "active",
    "pro_state": "verified",
    "admin_review_note": null,
    "linked_directory_pro_id": "pro_mimar_yemen"
  }
}
```

### 4.4 المتابعة عبر Google (`POST /api/v1/auth/google`)
- **الحالة عند النجاح:** `200 OK`

```json
// Request
{
  "id_token": "eyJhbGciOiJSUzI1NiIsImtpZCI6..."
}

// Response (200 OK — لمستخدم جديد قبل الشاشة 04)
{
  "token": "3|laravel_sanctum_token_example...",
  "is_new_user": true,
  "user": {
    "id": 16,
    "full_name": "علي محمد داهم",
    "email": "ali.dahem@gmail.com",
    "country_code": "+967",
    "phone_number": null,
    "onboarding_completed": false,
    "role": "member",
    "account_status": "active",
    "pro_state": "none",
    "admin_review_note": null,
    "linked_directory_pro_id": null
  }
}
```

### 4.5 استعادة كلمة المرور، الجلسة الحالية، وتحديث التواصل
- **`POST /api/v1/auth/forgot-password`:**
  - Request: `{ "email": "user@bunyan.ye" }`
  - Response (`200 OK` دائماً):
    ```json
    {
      "message": "أرسلنا تعليمات إعادة تعيين كلمة المرور إلى بريدك الإلكتروني في حال كان مسجلاً لدينا."
    }
    ```
- **`POST /api/v1/auth/reset-password`:** `{ "email": "...", "token": "...", "password": "...", "password_confirmation": "..." }` ← `200 OK`.
- **`GET /api/v1/auth/me` (`auth:sanctum`):** يُرجع `200 OK` مع كائن `{ "user": { ... } }`.
- **`PATCH /api/v1/auth/profile` (`auth:sanctum`):** يقبل `{ "full_name": "...", "country_code": "+967", "phone_number": "77xxxxxxx" }` ويُرجع `200 OK` مع `{ "user": { ... } }`.
- **`POST /api/v1/auth/logout` (`auth:sanctum`):** يلغي التوكن الحالي ويُرجع `200 OK` مع `{ "message": "تم تسجيل الخروج بنجاح." }`.

### 4.6 حالات الأخطاء القياسية (`Error Codes & Payloads`)

| كود HTTP | متى يُرجع؟ | صيغة الـ JSON المتوقعة في Flutter |
| :--- | :--- | :--- |
| **`422`** | خطأ تحقق في الحقول (بريد غير صالح، بريد مسجّل مسبقاً، كلمة مرور أقل من 8 أحرف، اسم أقل من حرفين) | ```json { "message": "يرجى التحقق من البيانات المدخلة.", "errors": { "email": ["هذا البريد الإلكتروني مستخدم بالفعل."] } } ``` |
| **`401`** | بيانات الدخول غير صحيحة (`login`) أو انتهاء صلاحية التوكن (`me`) | ```json { "error_code": "invalid_credentials", "message": "البريد الإلكتروني أو كلمة المرور غير صحيحة. يرجى التحقق والمحاولة مجدداً." } ``` |
| **`403`** | الحساب معلّق من قِبل الإدارة (`account_status = suspended`) | ```json { "error_code": "account_suspended", "message": "تم تعليق هذا الحساب من قِبل الإدارة.", "suspended_reason": "سبب التعليق الإداري" } ``` |
| **`429`** | تجاوز حد محاولات الدخول أو استعادة كلمة المرور (`Rate Limiting`) | ```json { "error_code": "too_many_attempts", "message": "تم تجاوز الحد المسموح للمحاولات. يرجى الانتظار قليلاً ثم المحاولة." } ``` |
