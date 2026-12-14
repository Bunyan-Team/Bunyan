# الوثيقة المرجعية الموحّدة للمصطلحات ومنطق العمل وبروتوكول التكامل (`BUNYAN Unified Contract`)

> [!IMPORTANT]
> **المرجع الحاكم للفريق بالكامل (`Single Source of Truth`):**
> تحلّ هذه الوثيقة جميع التضاربات المكتشفة بين فروع **`frontend`** (`Issue #3` — `@Ali778673009`)، و**`backend`** (`Issue #1` — `@engmalsayedit-rgb`)، و**`database`** (`Issue #4` و`PR #5` — `@ahmedobeed339-cmyk`). يلتزم جميع الأعضاء بالمسمّيات والمنطق الموثّق هنا قبل ربط الواجهات أو رفع `PRs` جديدة نحو `main`.

---

## 1. القرارات المعمارية والمصطلحات القياسية الموحّدة (`Canonical Naming`)

### أ) مفاتيح الجداول وأسماء الكيانات في PostgreSQL (`Backend Governance Naming`)
يُعتمد أسلوب المفاتيح الصريحة المنفّذ في هجرات `backend` لتوحيد كل من PostgreSQL وLaravel Resources وFlutter:

| الكيان | اسم الجدول الرسمي | المفتاح الأساسي (`PK`) |
| :--- | :--- | :--- |
| المستخدمون والحوكمة | `users` | `user_id` |
| المواقع الجغرافية | `locations` | `location_id` |
| ملفات أصحاب المشاريع | `owners` | `owner_id` |
| ملفات مقدّمي الخدمات (المهنيين) | `service_providers` | `provider_id` |
| خدمات مقدّم الخدمة المتعددة | `provider_services` *(يُضاف لـ `backend`)* | `(provider_id, service_name)` أو `provider_service_id` |
| مناطق تغطية مقدّم الخدمة | `provider_service_areas` *(يُضاف لـ `backend`)* | `area_id` |
| ألبومات معرض الأعمال وصورها | `provider_portfolio_albums`, `provider_portfolio_photos` *(تُضاف لـ `backend`)* | `album_id`, `photo_id` |
| سجل التدقيق الإداري غير القابل للتعديل | `administrative_records` | `record_id` |
| مشاريع البناء للمالك | `construction_projects` | `project_id` |
| طلبات الخدمة | `service_requests` | `request_id` |
| مرفقات المشروع/الطلب + تحديثات النطاق | `project_files`, `request_scope_updates` | `file_id`, `scope_update_id` |
| إدارة فرص المهني (`Houzz Pro CRM`) | `provider_lead_states` *(يُضاف لـ `backend`)* | `(request_id, provider_id)` |
| عروض الأسعار | `service_offers` | `offer_id` |
| المحادثات السياقية `1-to-1` والرسائل | `conversations`, `messages`, `message_attachments` | `conversation_id`, `message_id`, `attachment_id` |
| العقود، المراحل، التحديثات، الملاحق، التقييم، النزاعات | `contracts`, `project_stages`, `stage_updates`, `change_agreements`, `reviews`, `disputes` | `contract_id`, `stage_id`, `update_id`, `agreement_id`, `review_id`, `dispute_id` |

### ب) الغلاف القياسي للـ JSON API (`ApiResponse Envelope`)
تُرجع جميع مسارات Laravel هذا الغلاف الموحّد المنفّذ في `backend/app/Traits/ApiResponse.php`:

```json
// Success (200 / 201)
{
  "success": true,
  "message": "تمت العملية بنجاح.",
  "data": { ... },
  "meta": null
}

// Paginated (200)
{
  "success": true,
  "message": "تم جلب البيانات بنجاح.",
  "data": [ ... ],
  "meta": {
    "current_page": 1,
    "last_page": 5,
    "per_page": 15,
    "total": 68
  }
}

// Error (401 / 403 / 404 / 422 / 429 / 500)
{
  "success": false,
  "message": "رسالة خطأ واضحة بالعربية للمستخدم.",
  "error_code": "invalid_credentials",
  "errors": { "email": ["..."] }
}
```

> [!WARNING]
> **تصحيح تعارض توثيق `backend/AUTH_API.md`:** أمثلة الـ JSON داخل `backend/AUTH_API.md` ذكرت خطأً `"id"` و`"role"` و`"has_owner_profile"` في المستوى الجذري، بينما الكود الفعلي في `UserResource.php` و`AuthController.php` يرجع `"data": { "token": ..., "token_type": "Bearer", "expires_at": ..., "user": { "user_id", "full_name", "email", "phone", "avatar_url", "system_role", "account_status", "rejection_reason", "has_password", "has_profile", "profile", "terms_accepted_at", "created_at" } }`. **الكود الفعلي (`UserResource`) هو المعتمد** ويجب تحديث أمثلة `backend/AUTH_API.md` لتطابقه.

---

## 2. حل التضاربات السبعة (الجدول التفصيلي للربط)

### 1) دور المستخدم وحالة الحساب وحل حالة «الاختناق المغلق» (`Catch-22 Deadlock`) في PostgreSQL Trigger
- **المشكلة المكتشفة في `backend` (`f6a30cc`):**
  1. `AuthController::register` ينشئ **كل المستخدمين** (بمن فيهم المالك `owner`) بحالة `account_status = 'pending_approval'` وبصلاحية توكن مقصورة على `['account:read']`.
  2. في `2026_12_02_000001_create_bunyan_core_governance_tables.php`، يرفض الـ Trigger المسمى `trg_enforce_service_provider_rules` أي `INSERT` في جدول `service_providers` ما لم يكن `users.account_status = 'active'`!
  3. **النتيجة (طريق مسدود):** المهني الجديد يُسجَّل `pending_approval` فلا يستطيع إنشاء ملفه المهني أو رفع ترخيصه وصيغة العقد لتراجعهما الإدارة، والإدارة لا تجد ملفاً مهنياً لاعتماده؛ كما أن المالك (`owner`) يتعطل عن استكشاف الخدمات وإرسال الطلبات ومجبَر على إدخال `identity_number` عند إنشاء ملفه!
- **القرار النهائي المعتمد لتصحيح المنطق:**
  1. **صاحب المشروع (`system_role = 'owner'`):** يتفعّل حسابه **`account_status = 'active'` تلقائياً** عند التسجيل أو اختيار دور المالك، ويحق له إنشاء ملف `owners` وإرسال طلبات الخدمة فوراً. عمود `owners.identity_number` يكون **`NULLABLE`** أثناء التصفح والطلبات، ويُطلب استكماله فقط قبل توقيع أول عقد ملزم (`الشاشة 11`).
  2. **مقدّم الخدمة (`system_role = 'provider'`):**
     - يُسجَّل بحالة `account_status = 'pending_approval'` (أو يبدأ بملف مهني مسودة)، مع **تعديل الـ Trigger `trg_enforce_service_provider_rules`** ليسمح بـ `INSERT/UPDATE` في `service_providers` عندما يكون `users.account_status IN ('pending_approval', 'active')` بينما تظل `can_submit_bids = false` في الـ DB ويظل `verification_status IN ('draft', 'pending_review', 'needs_completion')` حتى تصدر الإدارة قرار القبول.
     - تُضاف الأعمدة التالية لجدول `service_providers`: `business_name VARCHAR(180) NOT NULL`, `category_code VARCHAR(30) NOT NULL`, `verification_status VARCHAR(25) NOT NULL DEFAULT 'draft' CHECK (verification_status IN ('draft', 'pending_review', 'needs_completion', 'verified'))`, `identity_doc_path TEXT`, `verified_at TIMESTAMPTZ`.
     - عند موافقة الإدارة (`POST /api/v1/admin/verifications/{providerId}/approve`): ينفّذ الخادم داخل Transaction: تحديث `users.account_status = 'active'` + `service_providers.verification_status = 'verified'` + `can_submit_bids = true` + `verified_at = now()` + توثيق `user_approval` في `administrative_records`.

**خريطة التطابق التام لحالات المهني بين Flutter وPostgreSQL:**

| في Flutter (`ProProfileState`) | في PostgreSQL (`service_providers.verification_status` + `users.account_status`) | الصلاحيات الفعلية |
| :--- | :--- | :--- |
| `ProProfileState.none` | لا يوجد سجل في `service_providers` (`system_role = 'owner'`) | يتصفح الدليل ويرسل الطلبات كمالك. |
| `ProProfileState.incomplete` | `verification_status = 'draft'` (`account_status = 'pending_approval'`) | يكمل خطوات الملف السبع؛ غير ظاهر في الدليل ولا يستقبل فرصاً. |
| `ProProfileState.underReview` | `verification_status = 'pending_review'` (`account_status = 'pending_approval'`) | بانتظار قرار الإدارة في لوحة المدير. |
| `ProProfileState.needsCompletion` | `verification_status = 'needs_completion'` (+ `users.status_reason`) | تعديل النواقص المذكورة في ملاحظة الإدارة وإعادة الإرسال. |
| `ProProfileState.verified` | `verification_status = 'verified'` و `users.account_status = 'active'` و `can_submit_bids = true` | ظاهر في الدليل ويستقبل الفرص ويرسل عروض الأسعار ويوقّع العقود. |

---

### 2) الفئات الأربع الرسمية (`category_code`) مقابل `provider_type`
- **المشكلة:** `LookupController` و`Flutter` يستخدمان `category_code` بأربع فئات: `engineering`, `contracting`, `craftsmen`, `materials`، بينما جدول `service_providers` يفرض `provider_type IN ('contractor', 'engineer', 'engineering_office', 'technician', 'supplier')` دون وجود عمود `category_code`. *(كما ورد خطأ إملائي قديم `crafts` في مسودة Roadmap القديمة).*
- **القرار الموحّد:** اعتماد **`category_code`** كتصنيف رئيسي رسمي من الـ 4 قيم الموحدة، وجعل **`provider_type`** تصنيفاً فرعياً اختيارياً/مستنتجاً داخل قاعدة البيانات كما يلي:

| `category_code` الرسمي (Flutter & Lookups) | الاسم العربي الرسمي | `provider_type` المقابل في `service_providers` |
| :--- | :--- | :--- |
| **`engineering`** | هندسة ومكاتب هندسية | `engineer` أو `engineering_office` *(الافتراضي من الـ API عند الاختيار العام)* |
| **`contracting`** | مقاولات وشركات | `contractor` |
| **`craftsmen`** *(يُمنع استخدام `crafts`)* | حرفيون | `technician` |
| **`materials`** | توريد مواد | `supplier` |

- **ملاحظة لغة الواجهة (`UI`):** التزم في واجهات `Flutter` بعرض التسمية المهنية بدون ألفاظ التوثيق المحظورة في مراجعات التصميم، بينما يُخزّن عمود `verification_status = 'verified'` في القاعدة للتحقق النظامي.

---

### 3) المواقع الجغرافية (`location_id`) وتغطية المهني (`provider_service_areas`)
- **الوضع الحالي:** `backend` زرع 27 موقعاً في جدول `locations` بمفاتيح `location_id` وربط `service_providers` بموقع واحد فقط؛ بينما `Flutter` و`database/sql` يدعمان معرفات نصية (`amanat_alasimah` / `sabain`) وتغطية المهني لعدة مديريات أو محافظات كاملة.
- **القرار الموحّد:**
  1. الاحتفاظ بجدول `locations` (`location_id 1..27`) وإضافة عمودين مساعدين: `governorate_slug VARCHAR(50)` و`directorate_slug VARCHAR(50)` لتسهيل الربط المباشر مع معرّفات Flutter الثابتة، وإرجاعهما في `GET /api/v1/lookups/locations`:
     - `amanat_alasimah`: `sabain`, `maeen`, `wahdah`, `safiyah`, `thawrah`, `tahrir`, `azal`, `shuub`, `old_sanaa`, `bani_alharith`
     - `sanaa_gov`: `sanhan`, `hamdan`, `bani_matar`, `arhab`
     - `aden`: `khormaksar`, `mansoora`, `sheikh_othman`, `crater`
     - `taiz`: `qahirah`, `mudhaffar`, `salah`
     - `ibb`: `dhihar`, `mashannah`, `jiblah`
     - `hadhramaut`: `mukalla`, `seiyun`, `tarim`
  2. إضافة جدول **`provider_service_areas`** (`area_id`, `provider_id`, `city` / `governorate_slug`, `location_id` nullable, `covers_entire_city` boolean) مع قيد `CHECK (covers_entire_city = true OR location_id IS NOT NULL)` ليعمل فلتر الدليل خارج المديرية ومحرك التوصية (`100` نقطة) بدقة.
  3. إضافة جداول **`provider_services`** و**`provider_portfolio_albums`** + **`provider_portfolio_photos`** لدعم الخدمات المتعددة وألبومات المشاريع المنفّذة (`+30` نقطة في خوارزمية التوصية).

---

### 4) المصادقة والتسجيل من خطوة/خطوتين (`Auth & Onboarding Alignment`)
- `POST /api/v1/auth/register` يقبل في الـ Backend الحقول: `email`, `password`, `full_name` *(أو يُكمل في الشاشة `04`)*, `phone`, `terms_accepted` *(boolean true)*, `system_role` (`'owner' | 'provider'`).
- **الاتفاق لتوافق الواجهة مع الخادم:**
  - تستدعي شاشة `EmailAuthScreen` التسجيل مع إمكانية استكمال `full_name` و`phone` و`system_role` في `UsageSelectionScreen` (`POST /api/v1/auth/complete-profile`)، أو تمرير `full_name` و`phone` مباشرة.
  - يجب إضافة مسارات المرحلة 1 (ب) في `backend`: `POST /api/v1/auth/google`، `PATCH /api/v1/auth/profile`، `POST /api/v1/auth/complete-profile`، `POST /api/v1/auth/forgot-password`، `POST /api/v1/auth/reset-password`، ومسار الإدارة `/api/v1/admin/verifications/*`.

---

### 5) الطلبات وإدارة الفرص على طراز `Houzz Pro` (`service_requests` + `provider_lead_states`)
- يُعتمد جدول `service_requests` من هجرات `backend` (`request_id, project_id, target_provider_id, visibility ('direct'|'published'), category_code, service_type, description, quick_specs JSONB, scope_version, status`) مع إضافة:
  - عمود `address_note VARCHAR(255) NULL` (`neighborhoodNote` في Flutter).
  - جدول **`request_scope_updates`** لتسجيل توضيحات المالك عند رفع `scope_version`.
  - جدول **`provider_lead_states`** لدعم الدفعة 1 من واجهات Houzz Pro المنفّذة في Flutter (`M13/M14/L16`):
    - `stage`: `'new_lead' | 'contacted' | 'site_visit_scheduled' | 'estimate_sent' | 'won' | 'archived'` (تطابق `ProLeadStage` في Flutter 100%).
    - `private_notes JSONB DEFAULT '[]'` (ملاحظات المعاينة الخاصة بالمهني — لا تظهر للمالك أبداً).
    - `shared_files JSONB DEFAULT '[]'` (ملفات ومخططات الفرصة).

---

### 6) المحادثات السياقية `1-to-1` (`conversations` & `messages`)
- جدول `conversations` في `backend` ممتاز ويمتلك قيد `UNIQUE(request_id, provider_id)` الذي يطابق عزل `1-to-1` المنفّذ في Flutter (`proParticipantId`).
- **التعديل المطلوب في جدول `messages` (`backend`):** إضافة:
  - `read_at TIMESTAMPTZ NULL` (لتشغيل شارة غير المقروء في `HouzzGlobalMessagesTab` وعلامتي `✓` / `✓✓`).
  - `offer_id BIGINT NULL REFERENCES service_offers(offer_id)` (لربط بطاقة عرض السعر داخل تسلسل المحادثة).
  - `is_system_scope_notice BOOLEAN NOT NULL DEFAULT false` (لبطاقة إشعار تحديث النطاق في المحادثة).

---

### 7) عروض الأسعار الاحترافية (`service_offers` — ترقية بنود `Houzz Pro`)
- **المشكلة:** جدول `service_offers` الحالي في `backend` يدعم بنداً واحداً فقط (`unit, quantity, price`) ولا يحتوي على مسودة `draft` ولا خصم ولا صلاحية عرض ولا سبب رفض.
- **التوحيد المعتمد في `service_offers`:**
  - `pricing_type IN ('lump_sum', 'itemized')` (تقابل `lumpSum` و`itemizedUnits` في Flutter; تعطيل قيد إجبار `unit`/`quantity` على الصف عند استخدام `itemized` بل تُحفظ البنود في `line_items_json`).
  - `coverage_type VARCHAR(30) NOT NULL DEFAULT 'labor_only' CHECK (coverage_type IN ('labor_only', 'labor_and_materials', 'design_and_supervision'))`.
  - `line_items_json JSONB NOT NULL DEFAULT '[]'` (كل عنصر: `{ id, title, unit, quantity, unit_price }`).
  - `discount_amount NUMERIC(14,2) NOT NULL DEFAULT 0`.
  - `validity_days INTEGER NOT NULL DEFAULT 15`.
  - `duration_days INTEGER NOT NULL` *(توحيد المدة كرقم أيام صريح بدلاً من نص `duration` فقط)*.
  - `show_unit_breakdown_to_owner BOOLEAN NOT NULL DEFAULT true`.
  - `milestones_json JSONB NOT NULL DEFAULT '[]'` (كل مرحلة: `{ id, title, percentage, estimated_days }` — مجموع النسب `100%`).
  - `status IN ('draft', 'sent', 'needs_reconfirmation', 'accepted', 'rejected', 'withdrawn')` (`declined` في Flutter ↔ `'rejected'` في DB؛ ويجب حجب `'draft'` تماماً عن المالك في الـ API!).
  - `rejection_reason TEXT NULL` و`viewed_by_owner_at TIMESTAMPTZ NULL`.

---

## 3. ملخص الملاحظات والأعمال المطلوبة من كل عضو الآن

### أ) لمطوّر الـ Backend (`@engmalsayedit-rgb` — فرع `backend` — Issue `#1`)
1. **عمل ممتاز حتى الآن:** بنية `Laravel 13 + Sanctum`، الـ `ApiResponse` Trait، `UserResource`، ومخطط الحوكمة والاختبارات الـ `24` في محلها تماماً.
2. **تصحيح تعارض التوثيق:** تحديث أمثلة JSON في `backend/AUTH_API.md` لتعكس `UserResource` الفعلي (`user_id`, `full_name`, `system_role`, `data.user`) وغلاف `ApiResponse`.
3. **إصلاح Deadlock المهني وتمكين المالك الفوري:**
   - تفعيل المالك (`owner`) مباشرة بحالة `active` عند التسجيل/الاستكمال وجعل `owners.identity_number` اختيارياً (`NULLABLE`) حتى توقيع العقد.
   - تعديل Trigger `trg_enforce_service_provider_rules` ليسمح بإنشاء/تعديل `service_providers` أثناء `account_status IN ('pending_approval', 'active')` مع إضافة `business_name`, `category_code`, `verification_status`, `identity_doc_path`, `verified_at`، وبقاء `can_submit_bids = false` حتى قرار الأدمن.
4. **استكمال مسارات المواقع والمهنيين:**
   - إضافة `governorate_slug` و`directorate_slug` لجدول `locations` و`LookupController`.
   - إضافة الجداول الأربعة (`provider_services`, `provider_service_areas`, `provider_portfolio_albums`, `provider_portfolio_photos`) لتغطية الشاشات `05–07` و`AdminApprovalController`.
5. **ترقية جداول الطلبات والعروض لدعم الدفعة 1 من Houzz Pro:**
   - إضافة `provider_lead_states`، و`messages.read_at / offer_id / is_system_scope_notice`، وترقية `service_offers` (بنود JSONB، `draft`، `discount_amount`، `validity_days`، `rejection_reason`، `viewed_by_owner_at`).

### ب) لمهندس قاعدة البيانات (`@ahmedobeed339-cmyk` — فرع `database` — Issue `#4` & PR `#5`)
1. **إصلاح خطأ المفتاح الأجنبي في SQL:** ملفا `database/sql/pro_profiles.sql` و`database/sql/projects.sql` يرجعان إلى `REFERENCES public.users(id)` بينما `users.sql` يعرّف المفتاح باسم `user_id` — سيؤدي ذلك إلى فشل التشغيل عند التنفيذ!
2. **توحيد الحوكمة مع Backend Migrations:**
   - تعديل `users.sql`: استبدال `system_role IN ('user','admin','moderator','guest')` و`account_status IN ('active','pending','suspended','disabled')` بالقيم المعتمدة رسمياً: `system_role IN ('admin', 'owner', 'provider')` و`account_status IN ('pending_approval', 'active', 'rejected', 'suspended')`، وجعل `password_hash` يقبل `NULL` لحسابات Google (`chk_users_auth_method`)، وقبول `+` في الهاتف (`^\+?[0-9]{7,20}$`).
   - اعتماد جدول `service_providers` (بدلاً من `pro_profiles`)، و`construction_projects` (بدلاً من `projects`)، وإضافة `owners` و`administrative_records` حسب [`DATABASE_SCHEMA_PLAN.md`](./DATABASE_SCHEMA_PLAN.md) المحدّث.
   - إضافة `governorate_slug` و`directorate_slug` في `locations.sql` وتحديث ملفات SQL المرفوعة في `PR #5` قبل الدمج مع `main`.

### ج) لمطوّر الواجهة (`@Ali778673009` — فرع `frontend` — Issue `#3`)
1. الحفاظ على ملف `frontend/docs/` محذوفاً من فرع `frontend` وإبقاء `docs/` الموحد في الجذر `main` فقط منعاً للتكرار.
2. بناء طبقة `BunyanApiClient` في Flutter لربط:
   - غلاف `ApiResponse` (`success`, `data`, `error_code`, `errors`) و`UserResource`.
   - ربط `ProProfileState` بـ `(account_status, profile.verification_status)`.
   - مطابقة `ServiceRequest` / `PriceOffer` (`declined` ↔ `rejected`, `itemizedUnits` ↔ `itemized`, `location_id` ↔ slugs) مع الوضع التجريبي المحلي كـ Fallback أثناء استكمال مراحل Backend `2–4`.
