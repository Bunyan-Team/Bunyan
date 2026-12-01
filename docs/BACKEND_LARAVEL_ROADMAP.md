# خارطة عمل مطور الخلفية وواجهات البرمجة (`Laravel + PostgreSQL + RESTful JSON APIs`)

هذا الدليل مخصّص لمطوّر الـ Backend (`@engmalsayedit-rgb`) للبدء الفوري بالتوازي مع استكمال شاشات Flutter (`08–15`).
**قرار معماري محدّث للفريق:** جميع الواجهات الرسومية — بما فيها **لوحة مدير النظام (`Flutter Web Admin`)** — يتم بناؤها في فرع `frontend` بـ `Flutter`. وبذلك **لا يحتاج مطوّر الـ Backend كتابة أي واجهات `Blade` أو `Filament`**، بل يركّز 100% على بناء **`RESTful JSON APIs`** (ومنها `/api/v1/admin/*`) ومنطق التحقق وحماية الصلاحيات (`403`).
المتطلبات الخاصة بـ **الدفعة 1 والدفعة 2 مقفلة ومستقرة بنسبة 100%** ومطابقة تماماً لنماذج البيانات المنفذة في [frontend/lib/domain/models/](../frontend/lib/domain/models/).

---

## المعمارية العامة وقواعد الأمان الحاكمة
- **الحزمة التقنية:** `PHP 8.2+` + `Laravel 11/12` + `PostgreSQL` + `Laravel Sanctum` (مصادقة API Tokens لتطبيق الجوال والويب ولوحة المدير).
- **البنية:** `Layered Modular Monolith` (تقسيم الوحدات: `Auth`, `Directory`, `Requests`, `OffersContracts`, `Projects`, `Admin`).
- **تخزين الملفات الخاصة (`Private Disk`):** وثائق الهوية/الترخيص، صيغة عقد المهني `PDF`، مرفقات الطلبات، والعقود الموقّعة **تُحفظ خارج `public/`** وتُخدم عبر Controllers محمية بـ `Policies` تُرجع **`403 Forbidden`** عند أي محاولة وصول من حساب غير مخوّل (معيار قبول إلزامي في الإصدار 03).
- **توحيد الدور (`Multi-Capability User`):** الحساب غير مقفل بدور واحد للأبد؛ كل مستخدم يمكنه إنشاء مشاريع وطلبات كمالك، وإذا أنشأ سجلاً في `pro_profiles` يتفعل له وضع «أعمالي» كمهني، بينما تصل حسابات `system_role = admin` إلى مسارات `/api/v1/admin/*` لعرضها في لوحة مدير النظام المبنية بـ `Flutter Web`.

---

## مخطط العلاقات الأساسي (`Core ERD Overview`)

```mermaid
erDiagram
    USERS ||--o| PRO_PROFILES : "has optional"
    USERS ||--o{ PROJECTS : "owns"
    CATEGORIES ||--o{ SERVICES : "contains"
    GOVERNORATES ||--o{ DIRECTORATES : "contains"
    PRO_PROFILES ||--o{ PRO_SERVICE_AREAS : "covers"
    PRO_PROFILES ||--o{ PRO_PORTFOLIO_ALBUMS : "showcases"
    PROJECTS ||--o{ SERVICE_REQUESTS : "groups"
    USERS ||--o{ SERVICE_REQUESTS : "creates"
    SERVICE_REQUESTS ||--o{ CONVERSATIONS : "has 1-to-1"
    SERVICE_REQUESTS ||--o{ OFFERS : "receives"
    OFFERS ||--o| CONTRACTS : "generates 1-to-1"
    CONTRACTS ||--o{ CONTRACT_STAGES : "splits into"
    CONTRACT_STAGES ||--o{ STAGE_UPDATES : "logs progress"
    CONTRACTS ||--o{ CHANGE_AGREEMENTS : "amends via"
    CONTRACTS ||--o| REVIEWS : "receives one"
```

---

## خطة التنفيذ على 4 دفعات متوازية (`Sprints`)

### الدفعة 1: التأسيس، المصادقة، والثوابت الجغرافية والفئات *(ابدأ بها فوراً — 100% مقفلة)*

1. **جدول `users` والمصادقة (`/api/v1/auth/*`):**
   - الحقول: `id, name, email (unique), password, google_id (nullable), phone, account_status (active|suspended), suspended_reason, suspended_at, role (member|admin)`.
   - النقاط المطلوبة: `POST /auth/register`, `POST /auth/login`, `POST /auth/google`, `POST /auth/forgot-password`, `POST /auth/logout`, `GET /auth/me`.
   - **منطق مهم:** منع الحسابات ذات الحالة `suspended` من تسجيل الدخول أو إصدار طلبات/عروض مع إرجاع رسالة سبب التعليق.

2. **جداول الثوابت والبيانات الأولية (`Seeders`):**
   - `governorates` & `directorates`: مطابقة للـ IDs المعتمدة في `lib/data/repositories/yemen_locations_repository.dart` (مثل `amanat_alasimah` ومديرياتها الـ 10: `sabain`, `maeen`, `wahdah`, `safiyah`, `thawrah`, `tahrir`, `azal`, `shuub`, `old_sanaa`, `bani_alharith`).
   - `categories`: الفئات الأربع الرسمية فقط (`engineering`, `contracting`, `craftsmen`, `materials`) مطابقة لـ `frontend/lib/data/repositories/home_repository.dart`.
   - `services`: أنواع العمل التابعة لكل فئة.
   - النقاط المطلوبة: `GET /api/v1/lookups/locations`, `GET /api/v1/lookups/categories`.

---

### الدفعة 2: الملف المهني، التوثيق، لوحة الإدارة، ودليل المهنيين *(ابدأ بها بعد الدفعة 1 — 100% مقفلة)*

1. **جداول المهني والتوثيق:**
   - `pro_profiles`: `id, user_id (unique), business_name, category_id, business_phone, headquarters_text, headquarters_governorate_id, bio, founded_year, years_experience, verification_status (draft|pending_review|needs_completion|verified), admin_review_note, identity_doc_path, contract_template_path, completed_projects_count (default 0), avg_rating (nullable), reviews_count (default 0)`.
   - `pro_services` (pivot: `pro_profile_id, service_id`).
   - `pro_service_areas`: `id, pro_profile_id, governorate_id, covers_entire_governorate (bool), directorate_id (nullable)`.
   - `pro_portfolio_albums` & `pro_portfolio_photos`: العنوان، الموقع، `service_id` (ربط بنوع العمل ليُستخدم في التوصية والفلاتر)، الوصف، الصور.

2. **واجهات المهني لإعداد ملفه (`/api/v1/pro/profile`):**
   - `GET /pro/profile` (جلب المسودة والحالة وملاحظة الإدارة إن وُجدت).
   - `PUT /pro/profile` (تحديث البيانات الأساسية وتغطية المناطق).
   - `POST /pro/profile/documents` (رفع وثيقة الهوية/الترخيص + صيغة العقد `PDF` في القرص الخاص).
   - `POST /pro/profile/submit-verification` (التحقق من اكتمال الـ 7 خطوات وتحويل الحالة إلى `pending_review`).
   - `POST /pro/portfolio/albums` (إدارة ألبومات الأعمال السابقة).

3. **واجهات الدليل العام والملف العام (`/api/v1/pros`):**
   - `GET /api/v1/pros`: يدعم فلاتر `q, governorate_id, directorate_id, category_id, work_type, verified_only, min_rating, with_portfolio`.
   - **قاعدة التصفية الجغرافية الدقيقة:** يظهر المهني إذا كان `covers_entire_governorate = true` لنفس المحافظة، أو `directorate_id` ضمن قائمة خدماته **حتى لو كان مقره الرئيسي في مديرية أو محافظة أخرى**.
   - **محرك التوصية الموزون (`100` نقطة):**
     - `30` نقطة: وجود ألبوم أعمال مرتبط بنفس `work_type` (أو `15` لمعرض عام).
     - `30` نقطة: السمعة البايزية + المشاريع المنجزة (مع منح المهني الجديد الموثّق رصيد بدء متوازن `15/30` لتجنب ظلم البدء البارد `Cold-Start`).
     - `20` نقطة: دقة التطابق الجغرافي للمديرية المطلوبة.
     - `20` نقطة: سنوات الخبرة وسرعة الاستجابة.
     - إرجاع مصفوفة `match_reasons` مع كل نتيجة (مثل `["ترخيص موثّق", "يقدّم إصلاح تسربات الأسطح"]` دون تكرار الموقع المكتوب في العنوان).
   - `GET /api/v1/pros/{id}`: يعرض الملف الكامل + الألبومات + التقييمات مع `pro_reply` (ويُخفي رقم الجوال الخاص ووثائق الهوية!).

4. **نقاط نهاية مدير النظام (`Admin RESTful JSON APIs` — تخدم واجهة `Flutter Web Admin` في `frontend`):**
   - جميع المسارات محمية بـ `auth:sanctum` + `admin` middleware (`403` لغير حسابات `system_role = admin`).
   - `GET /api/v1/admin/verifications`: طابور طلبات التوثيق (`pending_review` / `needs_completion`) مع روابط مؤقتة مخوّلة لمعاينة الهوية وصيغة العقد `PDF`.
   - `POST /api/v1/admin/verifications/{proId}/approve`: اعتماد المهني ومنحه شارة `ترخيص موثّق`.
   - `POST /api/v1/admin/verifications/{proId}/request-completion`: إرجاع الطلب مع ملاحظة إدارية إلزامية تظهر للمهني في شاشة `أعمالي`.
   - `GET /api/v1/admin/users` & `POST /api/v1/admin/users/{id}/suspend` | `.../reactivate`: إدارة تعليق/تفعيل الحسابات وإيقاف ظهور الحسابات المعلّقة من الدليل فوراً.
   - `GET /api/v1/admin/disputes` & `POST /api/v1/admin/disputes/{id}/resolve`: استعراض العقود المتنازع عليها (`Read-Only Audit`) وتوثيق قرار الإدارة في `admin_audit_logs`.

---

### الدفعة 3: طلبات الخدمة، الفرص، والمحادثة السياقية *(المحطة 3 — متزامنة مع الشاشتين 08–09)*

1. **جداول المحطة 3:**
   - `projects`: `id, owner_id, title, governorate_id, directorate_id, status`.
   - `service_requests`: `id, project_id, owner_id, category_id, service_id, governorate_id, directorate_id, address_note, visibility (direct|published), target_pro_id (nullable), description, quick_specs (jsonb), scope_version (int default 1), status (open|in_offers|contracted|closed|cancelled)`.
   - `service_request_attachments`: ملفات المخططات والصور في التخزين الخاص (`403` لغير المخوّلين).
   - `request_scope_updates`: سجل تاريخي لكل ترقية توضيح أضافه المالك لرفع `scope_version`.
   - `conversations` & `messages`: محادثة سياقية `1-to-1` بين المالك وكل مهني على حدة (مربوطة بـ `service_request_id`).

2. **القواعد الحاسمة في المنطق البرمجي:**
   - **ترقية الطلب المباشر (`POST /requests/{id}/publish`):** تحويل `visibility` من `direct` إلى `published` على **السجل نفسه (`id`)** مع الاحتفاظ بالمرفقات والمحادثة والعروض القائمة، وفتح ظهور الطلب للمهنيين الموثقين المطابقين فقط.
   - **قفل العروض عند تحديث النطاق:** عند تنفيذ `POST /requests/{id}/scope-clarifications` (إضافة معلومة من الاستفسار للوصف العام)، يزداد `scope_version` وتنتقل كل العروض المرسلة مسبقاً إلى حالة `needs_reconfirmation` ويُمنع قبولها من المالك حتى يؤكدها المهني أو يعدّلها.

---

### الدفعة 4: العروض، العقود الموحّدة، المراحل والاستلام، التقييم *(المحطتان 4 و5 — متزامنة مع الشاشات 10–14)*

1. **العروض (`offers`):**
   - الحقول: `id, service_request_id, pro_profile_id, scope_version_at_submit, scope_text, exclusions_text, currency (YER|SAR|USD), pricing_type (lump_sum|unit_rate), unit_name, quantity, unit_price, total_amount, duration_value, duration_unit (days|weeks|months), status (sent|needs_reconfirmation|accepted|rejected|withdrawn)`.
   - جدول `offer_milestones`: يبدأ بتسليم واحد افتراضياً أو عدة مراحل مقترحة (`sort_order, title, description, estimated_days`).

2. **العقود والتوقيع المزدوج (`contracts` & `contract_signatures`):**
   - ربط `1-to-1` بعرض واحد مقبول (`offer_id` unique) مع حماية `Idempotency` عند إعادة الإرسال بسبب ضعف الشبكة.
   - الحالات: `pending_both_signatures` ← `awaiting_counterparty_signature` ← `active` ← `completed` / `mutually_terminated` / `disputed`.
   - تسجيل توقيع كل طرف من حسابه (`signature_image_path`, `signed_at`, `ip_address`, `user_agent`, `agreed_terms = true`).
   - **توليد الـ `PDF` النهائي الموحّد (عند التوقيع الثاني):** دمج غلاف ملخص العرض وجدول المراحل + صفحات صيغة عقد المهني المعتمدة + التوقيعين وسجل الأحداث في ملف `PDF` واحد غير قابل للتعديل مع حفظ بصمته `document_sha256` وتوليد صفوف `contract_stages` تلقائياً.

3. **المراحل والاستلام واتفاق التغيير (`contract_stages`, `stage_updates`, `change_agreements`):**
   - عند رفع المهني تحديثاً (`POST /stages/{id}/updates`) بنسبة `100%`، تصبح حالة المرحلة إلزامياً `awaiting_handover`.
   - قرار المالك (`POST /stages/{id}/handover`): إما `accept` ← `accepted`، أو `request_correction` مع وصف الخلل ← `correction_requested` (ترجع للمهني لإعادة الإرسال).
   - `change_agreements`: ملحق تغيير (بند، أثر التكلفة، أثر الأيام) يتطلب موافقة وتوقيع الطرفين ولا يعدّل بيانات العقد الأصلي المقفلة.

4. **الإغلاق، الخلافات، والتقييم (`reviews` & `disputes`):**
   - عند قبول كل المراحل وإغلاق العقد كمكتمل: يزداد `pro_profiles.completed_projects_count` بمقدار `+1` آلياً.
   - تقييم واحد فقط لكل عقد مغلق استُلمت فيه أعمال (`rating 1..5`, `comment`, `pro_reply`, `pro_replied_at`) يُحدّث متوسط التقييم في جدول المهني.
   - واجهة في لوحة المدير لعرض العقود في حالة `disputed` (`Read-Only Audit`) لقراءة العقد والمراحل والمحادثة وتسجيل قرار الإدارة.

