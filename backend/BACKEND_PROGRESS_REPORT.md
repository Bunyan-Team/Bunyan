# تقرير تاريخي لحالة وخارطة عمل الواجهة الخلفية (`Backend Roadmap & Progress Report`) — المهمة `#1`

> [!IMPORTANT]
> **مراجعة 2026-12-22 (R2):** التقرير أدناه سجل تاريخي للمخطط السابق 16 جدولًا واختباراته المذكورة، وليس حالة اعتماد مخطط 28. نسب الإنجاز وعبارات «مكتمل» في الأقسام التاريخية لا تعني توافق API/SQL/Flutter الحالي. الخطة الجديدة تُقرأ من [ROADMAP](../docs/BACKEND_LARAVEL_ROADMAP.md) و[API Contract](../docs/API_CONTRACT_V1.md)، والفروقات الحالية وخطوات الانتقال من [API_UNIFICATION_REPORT.md](./API_UNIFICATION_REPORT.md). **لم يُشغّل اختبار جديد في تحديث التوثيق.**

## سجل تاريخي — قبل R2

هذا التقرير يوثّق ما تم إنجازه فعلياً على فرع **`backend`** (`Laravel 13 + Sanctum + PostgreSQL 18.2`) والخطة المرحلية المتبقية للتكامل الكامل مع واجهات `Flutter` (`frontend`).

---

## 1. ملخص الإنجاز العام في الـ Backend

| المرحلة | النطاق | الحالة | نسبة الإنجاز |
|---|---|---|:---:|
| **المرحلة 0: التأسيس والحوكمة** | `Laravel 13` + `Sanctum` + مخطط `PostgreSQL 18.2` (`16` جدولاً + `5` Triggers) + النماذج الـ 5 + الـ Seeders | ✅ **مكتمل ومختبر** | **100%** |
| **المرحلة 1 (الجزء أ): الغلاف الموحّد والمصادقة الأساسية** | `ApiResponse` Trait + معالجة الأخطاء في `bootstrap/app.php` + `UserResource` + `register/login/me/logout` + `lookups` | ✅ **مكتمل ومختبر** | **100%** |
| **المرحلة 1 (الجزء ب): استكمال الحساب والاعتماد الإداري** | `Google OAuth` + `profile` + `complete-profile` + `password` + `forgot/reset-password` + `AdminApprovalController` | ⏳ **الخطوة القادمة** | **0%** |
| **المرحلة 2: الملف المهني والدليل والإدارة** | بقية النماذج الـ 11 + القرص الخاص (`403`) + دليل المهنيين ومحرك التوصية (`100` نقطة) + `/api/v1/admin/*` | 📐 **مخطط للتنفيذ** | **0%** |
| **المرحلة 3: المشاريع والطلبات والمحادثة والعروض** | `construction_projects` + `service_requests` + قفل النطاق (`scope_version`) + المحادثة `1-to-1` + `service_offers` | 📐 **مخطط للتنفيذ** | **0%** |
| **المرحلة 4: العقود والتنفيذ والتقييم** | العقود المدمجة (`PDF + SHA-256`) + المراحل (`0–100%`) والاستلام + ملاحق التغيير + التقييم والنزاعات | 📐 **مخطط للتنفيذ** | **0%** |

---

## 2. تفاصيل ما تم إنجازه واختباره حتى الآن

### أ) قاعدة البيانات والحوكمة (`PostgreSQL 18.2`)
- **توحيد مصدر الحقيقة عبر Migrations:**
  - `2026_12_02_000001_create_bunyan_core_governance_tables.php`: الجداول الخمسة الأساسية (`locations`, `users`, `owners`, `service_providers`, `administrative_records`) مع المفاتيح المخصصة (`location_id`, `user_id`, `owner_id`, `provider_id`, `record_id`)، الفهارس، و**5 Triggers** نشطة في PostgreSQL:
    1. تطبيع البريد وتصفير `status_reason` عند التفعيل ومنع تغيير `system_role` عند وجود ملف فرعي.
    2. مزامنة إيقاف/رفض الحساب مع صلاحيات المالك ومقدم الخدمة تلقائياً.
    3. حوكمة إنشاء ملف `owners` (حساب `owner` و`active` فقط، ومنع الجمع مع `service_providers`).
    4. حوكمة إنشاء ملف `service_providers` (حساب `provider` و`active` فقط، ومنع الجمع مع `owners`).
    5. حماية `administrative_records` كـ `Immutable Audit Log` (منع `UPDATE` و`DELETE` والتحقق من صلاحية المدير النشط).
  - `2026_12_02_000002_create_bunyan_projects_and_requests_tables.php` و`2026_12_02_000003_create_bunyan_contracts_comms_and_admin_tables.php`: بقية جداول النظام الـ 11 مع قيود `CHECK` و`UNIQUE` و`FK` كاملة.
  - سكربتات ترقية البيانات القديمة في `database/migrations/sql/` مع دليل [`POSTGRESQL_GOVERNANCE_UPGRADE.md`](./POSTGRESQL_GOVERNANCE_UPGRADE.md).

### ب) النماذج والبيانات التأسيسية (`Models & Seeders`)
- النماذج الخمسة المضبوطة بالمفاتيح المخصصة والعلاقات: `Location`, `User` (`$authPasswordName = 'password_hash'`), `Owner`, `ServiceProvider`, `AdministrativeRecord`.
- ضبط `Relation::enforceMorphMap` في `AppServiceProvider`.
- `BunyanSeeder` (إدخال 27 موقعاً في 6 محافظات يمنية مطابقة لـ Flutter + مدير نظام افتراضي في بيئات التطوير) و`CoreGovernanceTestSeeder`.

### ج) الغلاف القياسي الموحّد (`Unified API Envelope`) ونقاط النهاية
- **`app/Traits/ApiResponse.php`:** توحيد استجابات النجاح (`successResponse`)، القوائم المرقّمة (`paginatedResponse`)، والأخطاء (`errorResponse`).
- **`bootstrap/app.php`:** تحويل استثناءات Laravel تلقائياً إلى الغلاف الموحّد مع `error_code` (`validation_error`, `unauthenticated`, `forbidden`, `not_found`, `too_many_attempts`, `server_error`).
- **`app/Http/Resources/UserResource.php`:** تمثيل موحّد لبيانات المستخدم (`user_id`, `full_name`, `email`, `phone`, `avatar_url`, `system_role`, `account_status`, `rejection_reason`, `has_password`, `has_profile`, `profile`, `terms_accepted_at`, `created_at`).
- **المسارات العاملة والمختبرة تحت `/api/v1`:**
  - `GET /health`
  - `GET /lookups/locations` & `GET /lookups/categories`
  - `POST /auth/register` (`throttle:6,1`)
  - `POST /auth/login` (`throttle:10,1` + حظر `suspended`/`rejected`)
  - `GET /auth/me` & `POST /auth/logout` (`auth:sanctum`)

### د) نتائج الاختبارات (`PHPUnit` على `PostgreSQL`)
- [`tests/Feature/CoreGovernanceSchemaTest.php`](./tests/Feature/CoreGovernanceSchemaTest.php) + [`tests/Feature/EmailAuthApiTest.php`](./tests/Feature/EmailAuthApiTest.php):
- **النتيجة المعتمدة:** `24 passed / 24 tests` (`138 assertions`).

---

## 3. خارطة التنفيذ السابقة (أرشيف، استُبدلت بخطة R2)

1. **استكمال المرحلة 1 (المصادقة والاعتماد الإداري):**
   - `POST /api/v1/auth/google` (دعم الدخول عبر Google بدون كلمة مرور `has_password: false`).
   - `PATCH /api/v1/auth/profile`، `POST /api/v1/auth/complete-profile`، `POST /api/v1/auth/password`، `POST /api/v1/auth/logout-all`.
   - `POST /api/v1/auth/forgot-password` & `POST /api/v1/auth/reset-password`.
   - `AdminApprovalController`: طابور الحسابات `pending_approval` وتنفيذ `approve` / `reject` / `suspend` مع التوثيق في `administrative_records`.
   - إضافة `LocationResource` وإتمام اختبارات المرحلة 1.
2. **المرحلة 2 (تخدم الشاشات 05–07 و15):** النماذج المتبقية، القرص الخاص (`403`)، الدليل ومحرك التوصية الموزون، ولوحة الإدارة.
3. **المرحلة 3 (تخدم الشاشات 08–10):** المشاريع، طلبات الخدمة، قفل النطاق (`scope_version`)، المحادثة السياقية، وعروض الأسعار.
4. **المرحلة 4 (تخدم الشاشات 11–14):** العقود والتوقيع المزدوج (`PDF + SHA-256`)، المراحل والاستلام، ملاحق التغيير، التقييم، والنزاعات.
