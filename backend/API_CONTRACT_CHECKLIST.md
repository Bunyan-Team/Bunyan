# قائمة تحقق الـ `REST APIs` والصلاحيات ولوحة الإدارة (`Laravel 13 + PostgreSQL 18.2`) — المهمة `#1`

هذا الملف المرجعي مخصّص لمطوّر الـ Backend (**`@engmalsayedit-rgb`**) على الفرع **`backend`**.
المواصفات التفصيلية والمنطق الهندسي موضّحة في: [`../docs/BACKEND_LARAVEL_ROADMAP.md`](../docs/BACKEND_LARAVEL_ROADMAP.md) و[`BACKEND_PROGRESS_REPORT.md`](./BACKEND_PROGRESS_REPORT.md).

---

## الدفعة 1: التأسيس، الحوكمة، الغلاف الموحّد، المصادقة، والثوابت *(قيد الاستكمال)*
- [x] تهيئة مشروع `Laravel 13` داخل مجلد `backend/` وربطه بقاعدة بيانات `PostgreSQL 18.2` وإعداد `.env.example`.
- [x] إعداد `Laravel Sanctum` وتطبيق مخطط الحوكمة (`user_id`, `password_hash`, `system_role`, `account_status`, `owners`, `service_providers`, `administrative_records` + 5 Triggers نشطة).
- [x] بناء الغلاف القياسي الموحّد (`ApiResponse` Trait + معالجة الأخطاء في `bootstrap/app.php` + `UserResource`).
- [x] `POST /api/v1/auth/register` — تسجيل حساب جديد (`pending_approval`) + إرجاع Token محدود الصلاحية (`account:read`) ضمن الغلاف الموحّد.
- [x] `POST /api/v1/auth/login` — دخول بالبريد + التحقق من `account_status` (`active` / `suspended` / `rejected`) وتسجيل `last_login_at`.
- [x] `POST /api/v1/auth/logout` & `GET /api/v1/auth/me` — استرجاع الجلسة عبر `UserResource` وإلغاء التوكن الحالي.
- [x] `GET /api/v1/lookups/locations` & `GET /api/v1/lookups/categories` — إرجاع المحافظات والمديريات الـ 27 والفئات الـ 4 ضمن الغلاف الموحّد.
- [x] تغطية البنية والمصادقة باختبارات `Feature Tests` على `PostgreSQL` (`24/24` اختباراً ناجحاً).
- [ ] `POST /api/v1/auth/google` — التحقق من `Google ID Token` وتسجيل الدخول/الإنشاء بدون كلمة مرور (`has_password: false`).
- [ ] `PATCH /api/v1/auth/profile` & `POST /api/v1/auth/complete-profile` & `POST /api/v1/auth/password` & `POST /api/v1/auth/logout-all`.
- [ ] `POST /api/v1/auth/forgot-password` & `POST /api/v1/auth/reset-password`.
- [ ] واجهات الحوكمة والاعتماد الإداري (`AdminApprovalController`: عرض الحسابات المعلّقة، `approve` / `reject` / `suspend` مع التوثيق الإلزامي في `administrative_records`).

## الدفعة 2: الملف المهني، التوثيق، لوحة المدير، ودليل المهنيين
- [ ] `GET /api/v1/pro/profile` & `PUT /api/v1/pro/profile` — جلب/تحديث بيانات المهني ونطاق التغطية.
- [ ] `POST /api/v1/pro/profile/documents` — رفع الهوية/الترخيص + صيغة العقد `PDF` في القرص الخاص (`Private Disk`).
- [ ] `POST /api/v1/pro/profile/submit-verification` — إرسال الطلب للمراجعة.
- [ ] `POST /api/v1/pro/portfolio/albums` — إضافة/تعديل ألبومات الأعمال السابقة.
- [ ] `GET /api/v1/pros` — فلاتر الدليل المترابطة + محرك التوصية الموزون (`100` نقطة).
- [ ] `GET /api/v1/pros/{id}` — الملف العام الكامل للمهني + التقييمات وردود المهني.
- [ ] **نقاط نهاية مدير النظام (`Admin RESTful JSON APIs` — تخدم واجهة `Flutter Web Admin`):**
  - [ ] حماية جميع المسارات بـ `auth:sanctum` + `admin` middleware (`403` لغير حسابات المدير).
  - [ ] `GET /api/v1/admin/verifications` / `approve` / `request-completion`.
  - [ ] `GET /api/v1/admin/users` & `suspend` / `reactivate`.
  - [ ] `GET /api/v1/admin/disputes` & `resolve` & `GET /api/v1/admin/audit-logs`.

## الدفعة 3: طلبات الخدمة، الفرص، والمحادثة السياقية *(المحطة 3)*
- [ ] `GET /api/v1/projects` & `POST /api/v1/projects` — إدارة مشاريع المالك.
- [ ] `POST /api/v1/requests` — إنشاء طلب خدمة (`visibility = direct | published`) + المرفقات الخاصة.
- [ ] `POST /api/v1/requests/{id}/publish` — ترقية الطلب المباشر إلى منشور على نفس الـ `id`.
- [ ] `GET /api/v1/pro/leads` — قائمة الفرص الواردة للمهني.
- [ ] `GET /api/v1/requests/{id}` — عرض الطلب والمرفقات للمالك أو المهني المخوّل فقط (`403` لغيره).
- [ ] `GET / POST /api/v1/requests/{id}/conversations/{proId}/messages` — محادثة `1-to-1` سرية بين الطرفين.
- [ ] `POST /api/v1/requests/{id}/scope-clarifications` — رفع `scope_version` وتحويل العروض السابقة إلى `needs_reconfirmation`.

## الدفعة 4: العروض، العقود الموحّدة، التنفيذ والاستلام، والتقييم *(المحطتان 4 و5)*
- [ ] `POST /api/v1/requests/{id}/offers` & `PUT /api/v1/offers/{id}` & `GET /api/v1/requests/{id}/offers`.
- [ ] `POST /api/v1/offers/{id}/accept` — إنشاء العقد المرتبط `1-to-1` (`Idempotent`).
- [ ] `GET /api/v1/contracts/{id}` & `POST /api/v1/contracts/{id}/sign` — التوقيع الإلكتروني المزدوج وتوليد `PDF` نهائي مختوم بـ `SHA-256`.
- [ ] `POST /api/v1/stages/{id}/updates` & `POST /api/v1/stages/{id}/handover` — تنفيذ المراحل (`0–100%`) والاستلام وطلب التعديل.
- [ ] `POST /api/v1/contracts/{id}/change-agreements` & `.../approve` — ملحق تغيير بعد التوقيع.
- [ ] `POST /api/v1/contracts/{id}/close` | `.../terminate` | `.../dispute`.
- [ ] `POST /api/v1/contracts/{id}/reviews` & `POST /api/v1/reviews/{id}/reply`.

## سياسات الأمان والحماية الإلزامية (`403 Forbidden Policies`)
- [ ] فحص تحميل جميع الملفات الخاصة عبر `Policies` تُرجع `403` لأي حساب غير مخوّل.
- [ ] فحص `Idempotency` عند تكرار طلب قبول العرض أو التوقيع بسبب ضعف الاتصال.
