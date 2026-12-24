# الخطة الهندسية الرسمية لقاعدة بيانات «بُنيان» — 28 جدولًا (`PostgreSQL 18` / `Laravel 13`) — المهمة `#4`

> [!IMPORTANT]
> **قرار الفريق المعتمد — مراجعة 2026-12-22 (R2):** نطاق بُنيان الرسمي **28 جدولًا**؛ هذه الخطة هي مرجع تصميم قاعدة البيانات في `main`، وتتضمن اعتماد الدور الواحد وتوسعة المشاريع وتوريث الموقع وتدقيق الإدارة ويجب أن تتطابق مع [وثيقة التوحيد المعماري](./UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md). المسميات والقواعد في هذه النسخة تُلغي التعارضات القديمة في فرعي `backend` و`database`.
>
> **حالة التنفيذ:** هذه خطة **مطلوبة التنفيذ** وليست إقرارًا بأن الجداول أو الـAPI قد تم تعديلها أو اختبارها. **Laravel Migrations** المصدر التنفيذي الوحيد للمخطط؛ ملفات `database/sql` نسخ SQL مرجعية مطابقة، لا تُشغَّل لإنشاء الجداول نفسها بالتوازي.

**المسؤول عن مراجعة SQL والتطابق:** `@ahmedobeed339-cmyk` (Issue `#4`، فرع `database`). **المسؤول عن Migrations وLaravel API:** `@engmalsayedit-rgb` (Issue `#1`، فرع `backend`). **مسؤول Flutter:** `@Ali778673009` (Issue `#3`، فرع `frontend`).

**قاعدة الحسم:** عند تعارض ملف قديم مع هذه الخطة، تُقدَّم هذه الخطة ووثيقة التوحيد. أي تعديل لاحق في عدد الجداول أو أسماء الحقول الجوهرية يتطلب مراجعة الفريق وتحديث المرجعين معًا.

---

## المبادئ والقواعد الهندسية الإلزامية (`PostgreSQL`)
1. **منع الحذف العشوائي للسجلات التعاقدية والمالية والتدقيقية:** تطبيق `ON DELETE RESTRICT` على العلاقات المرجعية في `projects`, `service_requests`, `offers`, `contracts`, `contract_stages`, `reviews`, `disputes`, `admin_records` وسجلات التوقيع والأحداث؛ لا يُستخدم `CASCADE` لإزالة تاريخ التعاقد، ويُعتمد `status` أو الحذف المنطقي فقط حيث تسمح السياسة.
2. **ضمان التفرد والسلامة المنطقية (`Data Integrity Constraints`):**
   - كل مستخدم يمتلك **ملفاً مهنياً واحداً على الأكثر**: `UNIQUE(user_id)` في `pro_profiles`.
   - كل عقد يرتبط **بعرض مقبول واحد فقط**: `UNIQUE(offer_id)` في `contracts`.
   - كل عقد مغلق يقبل **تقييماً واحداً فقط**: `UNIQUE(contract_id)` في `reviews`.
   - كل محادثة استفسار خاصة بين المالك ومهني واحد ضمن طلب محدد: `UNIQUE(service_request_id, pro_profile_id)` في `conversations`.
3. **دعم العملات والكميات بدقة مالية (`NUMERIC`):** استخدام `NUMERIC(14, 2)` للمبالغ، وتخزين العملة صراحة (`YER`, `SAR`, `USD`)، وتخزين الكميات `NUMERIC(12, 2)`.
4. **إخفاء الملفات الحساسة:** مسارات الهوية/الترخيص، صيغة العقد `PDF`، ومرفقات الطلب والعقد تبقى مسارات تخزين خاصة (`private_path`) ولا تُخزّن كروابط عامة مفتوحة.

---

## مخطط الكيانات والعلاقات (`Core ERD`)

```mermaid
erDiagram
    users ||--o| pro_profiles : "optional pro account"
    users ||--o{ projects : "owns"
    categories ||--o{ services : "has"
    categories ||--o{ pro_profiles : "classifies"
    users o|--o{ users : "approved_by"
    governorates ||--o{ directorates : "has"
    pro_profiles ||--o{ pro_services : "offers"
    services ||--o{ pro_services : "mapped"
    pro_profiles ||--o{ pro_service_areas : "covers"
    governorates ||--o{ pro_service_areas : "covered"
    directorates o|--o{ pro_service_areas : "covered when specific"
    pro_profiles ||--o{ pro_portfolio_albums : "showcases"
    services o|--o{ pro_portfolio_albums : "tagged"
    pro_portfolio_albums ||--o{ pro_portfolio_photos : "contains"
    projects ||--o{ service_requests : "groups"
    users ||--o{ service_requests : "creates"
    service_requests ||--o{ service_request_attachments : "attaches"
    service_requests ||--o{ request_scope_updates : "versions"
    service_requests ||--o{ conversations : "opens 1-to-1"
    users ||--o{ conversations : "owner"
    pro_profiles ||--o{ conversations : "provider"
    pro_profiles o|--o{ service_requests : "direct target"
    conversations ||--o{ messages : "holds"
    users ||--o{ messages : "sends"
    messages o|--o{ request_scope_updates : "source"
    service_requests ||--o{ offers : "receives"
    pro_profiles ||--o{ offers : "submits"
    offers ||--o{ offer_milestones : "proposes"
    offers ||--o| contracts : "1-to-1"
    service_requests ||--o{ contracts : "origin"
    projects ||--o{ contracts : "groups"
    users ||--o{ contracts : "owner"
    pro_profiles ||--o{ contracts : "provider"
    contracts ||--o{ contract_signatures : "signed by 2"
    users ||--o{ contract_signatures : "signer"
    contracts ||--o{ contract_events : "audits"
    users o|--o{ contract_events : "actor"
    contracts ||--o{ contract_stages : "executes"
    contract_stages ||--o{ stage_updates : "tracks 0-100"
    users ||--o{ stage_updates : "author"
    stage_updates ||--o{ stage_update_photos : "evidences"
    contracts ||--o{ change_agreements : "amends"
    users ||--o{ change_agreements : "requests"
    contracts ||--o| reviews : "rated once"
    users ||--o{ reviews : "reviewer"
    pro_profiles ||--o{ reviews : "rated"
    contracts ||--o{ disputes : "escalates"
    users ||--o{ disputes : "opened by"
    users o|--o{ disputes : "resolved by admin"
    users ||--o{ admin_records : "audits"
    directorates ||--o{ projects : "located in"
    categories ||--o{ service_requests : "classifies"
    services ||--o{ service_requests : "requested service"
    governorates ||--o{ projects : "located in"
```

---

## نطاق قاعدة البيانات المعتمد: `28` جدولاً

تم اعتماد الجداول الثمانية والعشرين المفصّلة في هذا الملف كنطاق الخطة المعمارية لقاعدة بيانات «بُنيان» في `main`، موزعة على أربع مجموعات:

| المجموعة | النطاق | عدد الجداول |
| :--- | :--- | ---: |
| 1 | الحسابات والثوابت والملف المهني | 10 |
| 2 | المشاريع وطلبات الخدمة والمحادثة السياقية | 6 |
| 3 | عروض الأسعار والعقود والتوقيع المزدوج | 5 |
| 4 | التنفيذ والاستلام والتعديلات والتقييم والإدارة | 7 |
| **الإجمالي المعتمد** | **قاعدة بيانات بُنيان** | **28** |

يُعتمد العدد `28` بدل أي أعداد سابقة (`21` أو `22`) عند توثيق نطاق العمل وقياس تغطية الجداول. اعتماد النطاق لا يعني اكتمال تنفيذ الجداول أو اجتياز اختبارات القيود والعلاقات والحوكمة؛ تُقيَّم حالة التنفيذ بصورة مستقلة.

---

## تفصيل الجداول الـ `28` موزعة على `4` مجموعات تنفيذية

### المجموعة 1: الحسابات والثوابت والملف المهني *(الأولوية القصوى — مطابقة للشاشات 01–07)*

| الجدول | الأعمدة والقيود الجوهرية | الملاحظات والتطابق مع Flutter |
| :--- | :--- | :--- |
| **`users`** | `user_id (BIGINT IDENTITY PK)`, `full_name`, `email (UNIQUE)`, `password_hash (NULLABLE)`, `google_id (UNIQUE NULLABLE)`, `phone`, `system_role ('admin'\|'owner'\|'provider')`, `account_status ('active'\|'pending_approval'\|'suspended'\|'rejected')`, `approved_by (FK users.user_id NULLABLE)`, `status_reason`, `email_verified_at`, `terms_accepted_at`, timestamps | المالك `owner` يصبح `active` عند التسجيل؛ المهني `provider` يبدأ `pending_approval`، ويمكنه رفع وثائقه قبل الاعتماد. قيد `CHECK` يضمن طريقة مصادقة صالحة (كلمة مرور أو Google). |
| **`governorates`** | `id (VARCHAR PK), name_ar, sort_order` | المعرّفات الرسمية الثابتة المذكورة في الجدول المرجعي أدناه. |
| **`directorates`** | `id (VARCHAR(50) PK)`, `governorate_id (VARCHAR(50) NOT NULL FK governorates.id ON DELETE RESTRICT)`, `name_ar`, `sort_order`, `UNIQUE(id, governorate_id)` | المديرية تتبع محافظة واحدة فقط؛ الزوج المركب يدعم ضمان تطابق المحافظة/المديرية في الجداول التابعة. |
| **`categories`** | `id (VARCHAR PK), title_ar, image_key, sort_order` | الفئات الأربع الرسمية فقط: `engineering, contracting, craftsmen, materials`. |
| **`services`** | `id (SERIAL PK), category_id (FK NOT NULL), title_ar, is_active, UNIQUE(id, category_id), UNIQUE(category_id, title_ar)` | أنواع العمل الفرعية الـ16؛ الزوج المركب يضمن تطابق فئة الطلب مع خدمته. |
| **`pro_profiles`** | `id SERIAL PK`, `user_id (UNIQUE FK users.user_id)`, `business_name`, `category_id (FK categories.id)`, `business_phone`, `headquarters_text`, `founded_year (nullable)`, `years_experience`, `bio`, `verification_status ('draft'\|'pending_review'\|'needs_completion'\|'verified')`, `can_submit_bids (BOOLEAN DEFAULT FALSE)`, `admin_review_note`, `identity_doc_path`, `contract_template_path`, `completed_projects_count (INT DEFAULT 0)`, `avg_rating (NUMERIC(3,2) DEFAULT 0)`, `reviews_count (INT DEFAULT 0)`, `verified_at`, timestamps | يسمح بإنشاء الملف أثناء `users.account_status = pending_approval`، ولا يسمح بالعروض إلا مع `active` + `verified` + `can_submit_bids = true`. |
| **`pro_services`** | `pro_profile_id (FK), service_id (FK), PRIMARY KEY (pro_profile_id, service_id)` | ربط المهني بأنواع العمل الفعلية التي يقدّمها. |
| **`pro_service_areas`** | `id (PK)`, `pro_profile_id (FK)`, `governorate_id (VARCHAR(50) NOT NULL FK)`, `directorate_id (VARCHAR(50) NULLABLE)`, `covers_entire_governorate (BOOLEAN NOT NULL DEFAULT FALSE)`، `CHECK` للتغطية، `FOREIGN KEY (directorate_id, governorate_id) REFERENCES directorates(id, governorate_id)` | إذا كانت التغطية لكل المحافظة يجب أن تكون المديرية `NULL`؛ وإلا فالمديرية مطلوبة وتابعة للمحافظة المحددة. |
| **`pro_portfolio_albums`** | `id (PK), pro_profile_id (FK), title, location_label, service_id (FK nullable), summary, created_at` | ربط الألبوم بـ `service_id` يغذّي نقاط التوصية (`30%`). |
| **`pro_portfolio_photos`** | `id (PK), album_id (FK), file_path, sort_order` | صور ألبوم الأعمال المنفّذة. |

### المجموعة 2: المشاريع وطلبات الخدمة والمحادثة السياقية *(المحطة 3)*

| الجدول | الأعمدة والقيود الجوهرية | القواعد المنطقية |
| :--- | :--- | :--- |
| **`projects`** | `id BIGINT IDENTITY PK`, `owner_id BIGINT NOT NULL FK users.user_id`, `title VARCHAR(200) NOT NULL`, `description TEXT NULL`, `project_type VARCHAR(30) NOT NULL`, `governorate_id VARCHAR(50) NOT NULL FK`, `directorate_id VARCHAR(50) NOT NULL`, `address_note TEXT NULL`, `status VARCHAR(20) NOT NULL DEFAULT 'active'`, `created_at`, `updated_at`; `UNIQUE(id, owner_id)`؛ FK مركب للموقع؛ CHECK للنوع والحالة | مالك واحد بدور owner؛ مشاريع متعددة؛ أنواع small, medium, residential_complex, villa, other؛ الحالات active, completed, archived. |
| **`service_requests`** | `id BIGINT IDENTITY PK`, `project_id BIGINT NOT NULL FK projects`, `owner_id BIGINT NOT NULL FK users.user_id`, `category_id VARCHAR(30) NOT NULL FK categories`, `service_id INTEGER NOT NULL FK services`, `title VARCHAR(200) NOT NULL`, `description TEXT NOT NULL`, `quick_specs JSONB NOT NULL DEFAULT '{}'`, `visibility VARCHAR(20) NOT NULL`, `target_pro_id INTEGER NULL FK pro_profiles`, `scope_version INTEGER NOT NULL DEFAULT 1`, `status VARCHAR(25) NOT NULL DEFAULT 'open'`, timestamps; FK (project_id, owner_id) → projects(id, owner_id)؛ FK (service_id, category_id) → services(id, category_id)؛ CHECK للوجهة والحالة والنسخة | الموقع يرث من المشروع؛ لا أعمدة governorate_id أو directorate_id أو address_note في الطلب. المالك والفئة يُحتفظ بهما مع ضمان التطابق؛ الخادم يستنتج المالك، ولا يقبل مدينة مستقلة. |
| **`service_request_attachments`** | `id (PK), service_request_id (FK), file_path, original_name, mime_type, size_bytes, created_at` | محفوظة في قرص خاص وتظهر للمؤهلين بالطلب فقط. |
| **`request_scope_updates`** | `id (PK), service_request_id (FK), version_number, added_note, source_message_id (nullable), created_at` | يسجل كل توضيح رفعه المالك للنطاق العام لرفع `scope_version`. |
| **`conversations`** | `id (PK), service_request_id (FK), owner_id (FK), pro_profile_id (FK), UNIQUE(service_request_id, pro_profile_id), created_at` | يضمن سرية المحادثة (`1-to-1`) بين المالك وكل مهني. |
| **`messages`** | `id (PK), conversation_id (FK), sender_user_id (FK), body, attachment_path (nullable), is_promoted_to_scope (BOOLEAN DEFAULT FALSE), read_at (nullable), created_at` | الرسائل والمرفقات السياقية. |

### المجموعة 3: عروض الأسعار والعقود والتوقيع المزدوج *(المحطة 4)*

| الجدول | الأعمدة والقيود الجوهرية | القواعد المنطقية |
| :--- | :--- | :--- |
| **`offers`** | `id (PK), service_request_id (FK), pro_profile_id (FK), scope_version_at_submit (INT), scope_text, exclusions_text, currency ('YER'\|'SAR'\|'USD'), pricing_type ('lump_sum'\|'unit_rate'), unit_name (nullable), quantity (NUMERIC(12,2) nullable), unit_price (NUMERIC(14,2) nullable), total_amount (NUMERIC(14,2)), duration_value (INT), duration_unit ('days'\|'weeks'\|'months'), status ('draft'\|'sent'\|'needs_reconfirmation'\|'accepted'\|'rejected'\|'withdrawn'), timestamps` | يدعم العملات الثلاث، والتسعير المقطوع أو بالوحدة، وقفل العرض عند تغير `scope_version`. |
| **`offer_milestones`** | `id (PK), offer_id (FK), sort_order, title, deliverable_summary, estimated_days` | يبدأ بمرحلة/تسليم واحد افتراضياً أو عدة مراحل. |
| **`contracts`** | `id (PK), service_request_id (FK), offer_id (UNIQUE FK), project_id (FK), owner_id (FK), pro_profile_id (FK), contract_number (UNIQUE), summary_snapshot (JSONB), pro_template_path_snapshot, merged_signed_pdf_path (nullable), document_sha256 (nullable), status ('pending_both_signatures'\|'awaiting_owner_signature'\|'awaiting_pro_signature'\|'active'\|'completed'\|'mutually_terminated'\|'disputed'), activated_at (nullable), closed_at (nullable), timestamps` | `UNIQUE(offer_id)` يمنع إنشاء عقدين لنفس العرض أو تكرار التفعيل عند إعادة الإرسال. |
| **`contract_signatures`** | `id (PK), contract_id (FK), signer_user_id (FK), signer_role ('owner'\|'pro'), signature_image_path, agreed_terms (BOOLEAN), signed_at, ip_address, UNIQUE(contract_id, signer_role)` | يوثق توقيع كل طرف باللمس من حسابه مرة واحدة فقط. |
| **`contract_events`** | `id (PK), contract_id (FK), actor_user_id (FK nullable), event_type, metadata (JSONB), created_at` | سجل التدقيق الزمني (`Activity Stream`) لإنشاء العقد وتوقيعه وتفعيله وإغلاقه. |

### المجموعة 4: التنفيذ، الاستلام، التعديلات، التقييم، والإدارة *(المحطة 5)*

| الجدول | الأعمدة والقيود الجوهرية | القواعد المنطقية |
| :--- | :--- | :--- |
| **`contract_stages`** | `id (PK), contract_id (FK), sort_order, title, deliverable_summary, progress_percent (SMALLINT CHECK 0..100), status ('pending'\|'in_progress'\|'awaiting_handover'\|'correction_requested'\|'accepted'), accepted_at (nullable), timestamps` | تتولد تلقائياً من `offer_milestones` عند تفعيل العقد؛ لا تُقبل إلا بقرار المالك. |
| **`stage_updates`** | `id (PK), contract_stage_id (FK), author_user_id (FK), update_type ('progress'\|'handover_accept'\|'correction_request'), progress_percent_snapshot (SMALLINT), notes, created_at` | يحفظ سجل كل تحديث تقدم وكل طلب تصحيح أو استلام مع صوره. |
| **`stage_update_photos`** | `id (PK), stage_update_id (FK), file_path, caption (nullable), captured_at` | صور الأدلة الميدانية المؤرخة. |
| **`change_agreements`** | `id (PK), contract_id (FK), sequence_number, requested_by_user_id (FK), reason, scope_delta_text, price_delta (NUMERIC(14,2)), duration_delta_days (INT), status ('pending_counterparty'\|'approved'\|'rejected'), owner_approved_at, pro_approved_at, created_at` | ملحق تعديل مستقل لا يمس العقد الأصلي إلا بموافقة الطرفين معاً. |
| **`reviews`** | `id (PK), contract_id (UNIQUE FK), reviewer_user_id (FK), pro_profile_id (FK), rating (SMALLINT CHECK 1..5), comment, pro_reply (nullable), pro_replied_at (nullable), created_at` | تقييم واحد موثّق لكل عقد مغلق + ردّ واحد رسمي للمهني. |
| **`disputes`** | `id (PK), contract_id (FK), opened_by_user_id (FK), reason, status ('open'\|'under_review'\|'resolved'), admin_resolution_note (nullable), resolved_by_admin_id (FK nullable), resolved_at, created_at` | مسار «رفع خلاف للإدارة» وتوثيق قرار الحل. |
| **`admin_records`** | `id BIGINT IDENTITY PK`, `admin_user_id BIGINT NOT NULL FK users.user_id ON DELETE RESTRICT`, `action_type VARCHAR(50) NOT NULL`, `target_type VARCHAR(40) NOT NULL`, `target_id BIGINT NOT NULL`, `notes TEXT NOT NULL`, `old_values JSONB NOT NULL DEFAULT '{}'`, `new_values JSONB NOT NULL DEFAULT '{}'`, `created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP` | سجل Append-only؛ مدير نشط مصرح له، تحقق الهدف حسب النوع، snapshots منتقاة خالية من الأسرار. منع UPDATE/DELETE ومنع TRUNCATE لصلاحية التطبيق. |

---

## البيانات الأولية المرجعية الثابتة (`Required Seeders IDs`)

يجب مطابقة المعرّفات التالية حرفيًا في الجداول المرجعية `categories` و`services` و`governorates` و`directorates` لضمان توافق مع Flutter وLaravel API. تُدرج عبر `ReferenceDataSeeder` باستخدام `upsert`.

1. **الفئات الأربع (`categories`):**
   - `engineering` — `هندسة ومكاتب هندسية` (`تصميم مخططات معمارية وإنشائية`، `إشراف هندسي ميداني على التنفيذ`، `فحص وتقييم هندسي لمبنى قائم`، `حصر كميات ومواصفات فنية`)
   - `contracting` — `مقاولات وشركات` (`بناء عظم أو تسليم مفتاح`، `ترميم وتوسعة مبنى سكني`، `إصلاح تسربات الأسطح والعزل المائي`، `تشطيبات متكاملة للواجهات والداخل`)
   - `craftsmen` — `حرفيون` (`تأسيس وصيانة الكهرباء المنزلية`، `أعمال السباكة والتمديدات الصحية`، `اللياسة والبلاط والسيراميك`، `الدهانات والديكورات الجبسية والنجارة`)
   - `materials` — `توريد مواد` (`توريد حديد تسليح وإسمنت وخرسانة`، `توريد أحجار بناء وبلك وياجور`، `توريد مواد سباكة وكهرباء وإنارة`، `توريد بلاط ورخام وأخشاب بناء`)

2. **المحافظات والمديريات المبدئية (`governorates` & `directorates`):**
   - `amanat_alasimah` (**أمانة العاصمة**): `sabain` (السبعين)، `maeen` (معين)، `wahdah` (الوحدة)، `safiyah` (الصافية)، `thawrah` (الثورة)، `tahrir` (التحرير)، `azal` (آزال)، `shuub` (شعوب)، `old_sanaa` (صنعاء القديمة)، `bani_alharith` (بني الحارث).
   - `sanaa_gov` (**محافظة صنعاء**): `sanhan` (سنحان وبني بهلول)، `hamdan` (همدان)، `bani_matar` (بني مطر)، `arhab` (أرحب).
   - `aden` (**عدن**): `khormaksar`, `mansoora`, `sheikh_othman`, `crater`.
   - `taiz` (**تعز**): `qahirah`, `mudhaffar`, `salah`.
   - `ibb` (**إب**): `dhihar`, `mashannah`, `jiblah`.
   - `hadhramaut` (**حضرموت**): `mukalla`, `seiyun`, `tarim`.

---

## الفهارس الضرورية لتسريع الاستعلامات (`Performance Indexes`)
- `idx_pro_profiles_directory ON pro_profiles (verification_status, category_id, avg_rating DESC, completed_projects_count DESC)`
- `idx_pro_service_areas_lookup ON pro_service_areas (governorate_id, directorate_id, covers_entire_governorate, pro_profile_id)`
- `idx_service_requests_matching ON service_requests (visibility, status, category_id, service_id, project_id)`
- `idx_projects_location_lookup ON projects (governorate_id, directorate_id, id)` — فهرس داعم للربط الجغرافي.
- `idx_offers_request ON offers (service_request_id, status)`
- `idx_contract_stages_order ON contract_stages (contract_id, sort_order)`

---

## ترتيب ملفات Laravel Migrations الإلزامي (28 جدولًا)

**Migration مستقل لكل جدول**، مع ترتيب زمني تصاعدي حسب الاعتماديات. هذا ترتيب الجداول المرجعي، وتُنشأ Migrations إضافية منفصلة لدوال PostgreSQL وTriggers والقيود المؤجلة (ليست جداول جديدة).

| الترتيب | اسم جدول Migration | الترتيب | اسم جدول Migration |
|---:|---|---:|---|
| 01 | `users` | 15 | `conversations` |
| 02 | `governorates` | 16 | `messages` |
| 03 | `directorates` | 17 | `offers` |
| 04 | `categories` | 18 | `offer_milestones` |
| 05 | `services` | 19 | `contracts` |
| 06 | `pro_profiles` | 20 | `contract_signatures` |
| 07 | `pro_services` | 21 | `contract_events` |
| 08 | `pro_service_areas` | 22 | `contract_stages` |
| 09 | `pro_portfolio_albums` | 23 | `stage_updates` |
| 10 | `pro_portfolio_photos` | 24 | `stage_update_photos` |
| 11 | `projects` | 25 | `change_agreements` |
| 12 | `service_requests` | 26 | `reviews` |
| 13 | `service_request_attachments` | 27 | `disputes` |
| 14 | `request_scope_updates` | 28 | `admin_records` |

**اعتمادية مؤجلة مهمة:** `request_scope_updates.source_message_id` يشير اختياريًا إلى `messages.id`؛ لا تُنشأ هذه العلاقة في Migration الجدول رقم 14 قبل وجود `messages`. تُضاف FK في Migration لاحقة بعد الجدول 16، أو يُعدّل الترتيب دون تغيير عدد الجداول.

**الهوية المرجعية:** المفتاح الأساسي في `users` هو **`user_id` فقط**، أما بقية الجداول الرقمية فتستخدم `id` ما لم ينص تصميم معتمد لاحق على خلاف ذلك. `governorates.id` و`directorates.id` و`categories.id` معرفات نصية ثابتة. `pro_services` جدول ربط بمفتاح مركب.

## سياسة الحسابات والأدوار (ملزمة لـSQL وLaravel وFlutter)

**حساب واحد = دور واحد ثابت (يجب أن يمنع Trigger تغيير الدور لحساب التطبيق حتى دون ملف مهني):** `system_role` قيمة مفردة NOT NULL؛ لا يوجد تبديل دوري بين المالك والمهني ولا جدول `owners` أو pivot للأدوار في الإصدار الحالي. التسجيل العام يقبل `owner` أو `provider` فقط؛ حساب المدير ينشأ بمسار إداري محمي، والمدير الأول بإجراء تأسيس موثق ومقيد، لا من التطبيق العام. لا يغيّر المستخدم دوره عبر API؛ أي ترحيل استثنائي لاحق يحتاج قرارًا ومراجعة العلاقات والسجل التاريخي.

```sql
ALTER TABLE public.users
    ADD CONSTRAINT chk_users_system_role
    CHECK (system_role IN ('admin', 'owner', 'provider'));

ALTER TABLE public.users
    ADD CONSTRAINT chk_users_account_status
    CHECK (account_status IN ('active', 'pending_approval', 'suspended', 'rejected'));
```

- **المالك:** يُسجَّل بدور `owner` وحالة `active` فورًا، ويملك أكثر من مشروع بواسطة `projects.owner_id → users.user_id`. لا يُنشأ جدول `owners` مستقل.
- **المهني:** يُسجَّل بدور `provider` وحالة `pending_approval`؛ يستطيع إنشاء `pro_profiles` وتعديله ورفع الوثائق، دون السماح بإرسال عرض. عند عدم اكتمال الحقول الإلزامية يبقى التقدم محليًا/في نموذج التهيئة حتى حفظ سجل صالح؛ لا تُفرض قيم وهمية ولا تُخفف القيود بلا مراجعة.
- **اعتماد المهني:** في Transaction واحدة تُحدَّث `users.account_status = 'active'` و`pro_profiles.verification_status = 'verified'` و`pro_profiles.can_submit_bids = true`، مع إدراج سجل في `admin_records`.
- **رفض/تعليق المهني:** يُمنع إرسال عروض جديدة دون حذف العقود أو العروض أو الأحداث السابقة.
- **التحقق من صلاحية العرض في Laravel:** يجب اجتماع `system_role = 'provider'` و`account_status = 'active'` و`verification_status = 'verified'` و`can_submit_bids = true`. لا يعتمد المنع على Flutter فقط.
- لا يُستخدم `pending`؛ الاسم الوحيد لحالة الانتظار هو `pending_approval`.
- البريد يُطبَّع، ويُضمن وجود طريقة مصادقة صحيحة (كلمة مرور مجزأة أو Google ID)، مع قواعد تحقق مناسبة للهاتف وسبب التعليق/الرفض.

## سياسة المحافظة والمديرية (إلزامية بثلاث طبقات)

**لا يجوز اختيار المديرية قبل المحافظة، ولا يجوز حفظ مديرية لا تتبع المحافظة المختارة.**

**PostgreSQL — الضمان النهائي:**

```sql
-- عند إنشاء directorates، مع وجود governorates مسبقًا:
-- governorate_id VARCHAR(50) NOT NULL REFERENCES governorates(id) ON DELETE RESTRICT
ALTER TABLE public.directorates
    ADD CONSTRAINT uq_directorates_id_governorate UNIQUE (id, governorate_id);

-- بعد إنشاء projects:
ALTER TABLE public.projects
    ADD CONSTRAINT fk_projects_directorate_governorate
    FOREIGN KEY (directorate_id, governorate_id)
    REFERENCES public.directorates(id, governorate_id)
    ON DELETE RESTRICT;

-- لا توجد أعمدة موقع في service_requests؛ يقرأ الموقع عبر join مع projects.

-- عند إنشاء pro_service_areas، تُطبّق قاعدة التغطية:
ALTER TABLE public.pro_service_areas
    ADD CONSTRAINT chk_pro_service_areas_coverage
    CHECK (
      (covers_entire_governorate = TRUE AND directorate_id IS NULL)
      OR
      (covers_entire_governorate = FALSE AND directorate_id IS NOT NULL)
    );
-- مع FOREIGN KEY (directorate_id, governorate_id)
-- REFERENCES directorates(id, governorate_id) ON DELETE RESTRICT.
```

**تنبيه تنفيذي:** يجب أن يكون `governorate_id` و`directorate_id` في `projects` فقط من نوع `VARCHAR(50) NOT NULL`؛ ويكون `governorate_id` في `pro_service_areas` غير قابل لـNULL، بينما `directorate_id` اختياري عند تغطية المحافظة كاملة. قيود FK المركبة لا تغني عن FK مستقل لـ`governorate_id` عند السماح بمديرية `NULL`.

**Laravel:** عند إنشاء/تعديل المشروع أو منطقة التغطية يجب أن يتحقق Form Request من وجود المحافظة أولًا، ثم أن `directorate_id` تتبع `governorate_id` المختارة، وإعادة `HTTP 422` مع رسالة واضحة عند عدم التطابق.

**Flutter:** اختيار المحافظة إلزامي أولًا؛ المديرية تكون معطلة حتى اختيار المحافظة؛ تعرض المديريات التابعة فقط؛ عند تغيير المحافظة يُمسح اختيار المديرية السابق وتُحمَّل القائمة الجديدة.

**اختبارات القبول:** محافظة بلا مديرية (في مشروع يتطلب مديرية) تُرفض؛ مديرية بلا محافظة تُرفض؛ مديرية تابعة لمحافظة أخرى تُرفض حتى لو أرسلت من API مباشرة؛ تغطية محافظة كاملة لا تسمح بقيمة `directorate_id`.

## القيود والفهارس ومشغلات الحوكمة

### قواعد سلامة البيانات

1. `UNIQUE(pro_profiles.user_id)`؛ `UNIQUE(contracts.offer_id)`؛ `UNIQUE(reviews.contract_id)`؛ `UNIQUE(conversations.service_request_id, conversations.pro_profile_id)`؛ `UNIQUE(contract_signatures.contract_id, contract_signatures.signer_role)`.
2. `CHECK(contract_stages.progress_percent BETWEEN 0 AND 100)` و`CHECK(reviews.rating BETWEEN 1 AND 5)`، مع نوع `SMALLINT` لهذين الحقلين.
3. جميع العملات محصورة في `YER` و`SAR` و`USD`، وكل قيم `status` و`visibility` و`signer_role` و`pricing_type` تُقيد صراحةً بقيم مخطط الجداول أعلاه.
4. المبالغ `NUMERIC(14,2)` والكميات `NUMERIC(12,2)`؛ حقول `JSONB` تستخدم القيمة الافتراضية `'{}'` للكائنات و`'[]'` للقوائم بحسب دلالتها، مع `NOT NULL` عند الحاجة.
5. **حماية السجل التاريخي:** `ON DELETE RESTRICT` في العلاقات التعاقدية والمالية والتدقيقية. لا يُحذف تاريخ العروض والعقود والتوقيعات والتقييمات والتعديلات والنزاعات بالحذف المتسلسل.
6. **قاعدة واحدة للعقد المقبول:** `UNIQUE(contracts.offer_id)` يمنع تكرار عقد لنفس العرض؛ ويجب ضمان عدم قبول عرضين لنفس طلب الخدمة عبر Transaction/قيد مناسب، لأن هذا القيد وحده لا يمنع ذلك.

### قيود R2 للمشاريع والطلبات (تصميم تنفيذي مستهدف)
- `projects.project_type`: `CHECK (project_type IN ('small','medium','residential_complex','villa','other'))`؛ هذه قائمة تصنيف واجهة واحدة معتمدة رغم خلط الحجم ونوع المبنى. فصل الحجم عن نوع البناء توصية لاحقة غير معتمدة.
- `projects.status`: active → completed → archived؛ الإغلاق الصريح للمالك بعد التحقق من عدم وجود طلبات/عقود غير منتهية. لا حذف للسجلات المرتبطة.
- `projects.owner_id` يشير إلى users.user_id بدور owner؛ لا تغيير ملكية المشروع أثناء الارتباط بسجلات. تحقق Laravel وTrigger من الدور والملكية عند الكتابة؛ CHECK العادي لا يتحقق من صف بجدول آخر.
- `service_requests.status`: open, in_offers, contracted, closed, cancelled؛ الإلغاء قبل التعاقد فقط؛ direct → published على السجل نفسه مع تفريغ target_pro_id وحفظ المرفقات والمحادثات والعروض.
- `quick_specs` كائن JSONB (وليس مصفوفة) مع قواعد تحقق حسب الخدمة. `scope_version >= 1`؛ لا قبول عرض قديم.
- لا تُقرأ المحافظة والمديرية من مدخلات الطلب؛ الـJOIN على projects يحكم المطابقة. تعديل موقع مشروع مرتبط بطلبات مفتوحة أو عقود يجب أن يُمنع أو يخضع لاحقًا لسياسة تغيير نطاق معتمدة؛ التوصية التنفيذية الآمنة: منعه بعد أول طلب غير ملغى حتى مراجعة الفريق.
- نفس مالك المشروع/الطلب ونفس فئة الخدمة إلزاميان. أمثلة القيود المستهدفة تُطبق في Migrations بعد فحص البيانات (لا تنفذ مرتين):
```sql
ALTER TABLE projects ADD CONSTRAINT uq_projects_id_owner UNIQUE (id, owner_id);
ALTER TABLE services ADD CONSTRAINT uq_services_id_category UNIQUE (id, category_id);
ALTER TABLE service_requests
  ADD CONSTRAINT fk_requests_project_owner
    FOREIGN KEY (project_id, owner_id) REFERENCES projects(id, owner_id) ON DELETE RESTRICT,
  ADD CONSTRAINT fk_requests_service_category
    FOREIGN KEY (service_id, category_id) REFERENCES services(id, category_id) ON DELETE RESTRICT,
  ADD CONSTRAINT chk_requests_target
    CHECK ((visibility = 'direct' AND target_pro_id IS NOT NULL)
        OR (visibility = 'published' AND target_pro_id IS NULL)),
  ADD CONSTRAINT chk_requests_scope_version CHECK (scope_version >= 1),
  ADD CONSTRAINT chk_requests_quick_specs_object CHECK (jsonb_typeof(quick_specs) = 'object');
```
لا يُسقط موقع الطلب أو الحقول القديمة قبل جرد الفروقات مع موقع المشروع، وحفظ التاريخ وبناء خطة backfill/ترحيل قابلة للتحقق.

### حوكمة admin_records (R2)
- يسمح `action_type` بالقيم provider_approval, provider_rejection, request_completion, user_suspension, user_reactivation, project_review, contract_audit, dispute_resolution, admin_creation, system_note. `target_type` محصور في user, pro_profile, project, contract, dispute؛ يجب توافق نوع الإجراء مع الهدف (system_note يُربط بكيان موجود). `target_id > 0`.
- `admin_user_id REFERENCES users(user_id) ON DELETE RESTRICT`؛ Trigger إدراج يتحقق من admin نشط ووجود الهدف ونوعه. التفويض بحسب Policy على الخادم؛ التعدد الشكلي للهدف ليس FK حقيقيًا؛ منع حذف الأهداف التاريخية وضبط وصول الكتابة.
- `old_values` و`new_values` كائنان JSONB افتراضيًا {}; حفظ فقط الحالة والحقول المسموح بها قبل/بعد، دون الهوية أو كلمات المرور أو التوكنات أو روابط الوثائق. الملاحظات مبررة وإلزامية.
- كل قرار اعتماد/رفض/تعليق/حل نزاع مع سجل التدقيق في Transaction واحدة؛ إن فشل الإدراج يتراجع التغيير. لا تُمنح صلاحية UPDATE/DELETE/TRUNCATE للحساب التشغيلي؛ Trigger يمنع UPDATE/DELETE، وتبقى صلاحيات مالك القاعدة تحت إدارة منفصلة.
- لا يُستبدل contract_events بسجل الإدارة ولا تُنشأ جداول تدقيق مزدوجة. تصحيح مفاتيح FK ومسميات record_id/record_type/related_entity_* القديمة بعد التحقق من الأرشيف.
- توصية تنفيذية: فهارس admin_records(admin_user_id, created_at) وadmin_records(target_type,target_id,created_at)، مع اختبار استعلامات التدقيق.

### PL/pgSQL Triggers

- **منع العبث:** Trigger قبل `UPDATE` أو `DELETE` على `admin_records` و`contract_events` و`request_scope_updates` يرفع `RAISE EXCEPTION`. يُنشأ عبر Laravel Migration بعد وجود الجداول.
- **تحديث التقييم:** Trigger بعد إدراج تقييم في `reviews` يعيد حساب `pro_profiles.avg_rating` و`reviews_count` من التقييمات الفعلية، مع اختبار حالات عدم وجود تقييمات والتزامن.
- **تغيير نطاق الطلب:** Trigger عند زيادة `service_requests.scope_version` يغير عروض `offers` ذات `status = 'sent'` إلى `needs_reconfirmation`؛ لا يمس العروض المقبولة أو المغلقة.
- **التحقق من المهني:** لا تمنع Triggers إنشاء/تعديل `pro_profiles` عندما يكون حساب المهني `pending_approval`، لكن تمنع إرسال عرض قبل التوثيق.

### الفهارس الخمسة الإلزامية

الأسماء الخمسة وتعريفاتها المعدّلة في قسم **Performance Indexes** ملزمة، ويضاف `idx_projects_location_lookup` لدعم موقع الطلب الموروث. تُنشأ عبر Migrations مرة واحدة مع اختبار `EXPLAIN` لاستعلامات الدليل والبحث والعروض والمراحل. لا تُنشأ فهارس على أعمدة حُذفت من الطلب.

## بيانات Seeder المرجعية (لا تُغيَّر معرّفاتها)

- **4 فئات:** `engineering`, `contracting`, `craftsmen`, `materials`.
- **16 خدمة:** أربع خدمات لكل فئة؛ الأسماء العربية الأساسية مذكورة في قسم **Required Seeders IDs** أعلاه، وتُربط عبر `services.category_id`.
- **6 محافظات / 27 مديرية:** يجب اعتماد معرفات `governorates.id` و`directorates.id` الواردة أعلاه **حرفيًا**. المديريات اليمنية المعروضة بالأسماء العربية، وفق التسلسل:
  - `aden`: `khormaksar` (خور مكسر)، `mansoora` (المنصورة)، `sheikh_othman` (الشيخ عثمان)، `crater` (صيرة/كريتر).
  - `taiz`: `qahirah` (القاهرة)، `mudhaffar` (المظفر)، `salah` (صالة).
  - `ibb`: `dhihar` (الظهار)، `mashannah` (المشنة)، `jiblah` (جبلة).
  - `hadhramaut`: `mukalla` (مدينة المكلا)، `seiyun` (سيئون)، `tarim` (تريم).
- تُستخدم `upsert` مع مفاتيح التفرد المناسبة لتفادي التكرار. يجب التحقق من الأعداد (`4`، `16`، `6`، `27`) في اختبارات Seeders.

## سياسة التنفيذ والتسليم بين الفروع

| الطرف | المطلوب | دليل القبول |
|---|---|---|
| **Database** — `@ahmedobeed339-cmyk` | مراجعة الـ28 جدولًا في `database/sql`، تصحيح FK إلى `users.user_id`، مطابقة SQL مع Migrations، إعداد فهارس وقيود وSeeders، وتقرير الفروقات | جدول مقارنة SQL ↔ Migrations، فحص `pg_constraint` و`pg_indexes`، وتقرير نتائج اختبارات المرجعية |
| **Backend** — `@engmalsayedit-rgb` | إنشاء/ترقية Laravel Migrations مستقلة لكل جدول، تحديث Models/Relations/Controllers/Resources/Validation/Policies، تنفيذ Triggers وAPI المحافظات والمديريات | نجاح `php artisan migrate` على قاعدة اختبار، ونجاح اختبارات التسجيل والتوثيق والعروض والعقود |
| **Frontend** — `@Ali778673009` | تحديث Flutter API Models وعمليات اختيار المحافظة والمديرية وحالات التسجيل والعروض والعقود | اختبار واجهة: المديرية معطلة قبل المحافظة، وتصفيرها عند تغيير المحافظة، والتوافق مع استجابات API |

**التسلسل:** (1) مراجعة التصميم والتسمية → (2) Migrations Laravel → (3) مطابقة SQL المرجعي → (4) Seeders → (5) اختبارات PostgreSQL/Laravel/Flutter → (6) Pull Requests ومراجعة مشتركة قبل الدمج.

**ممنوع** تنفيذ `migrate:fresh` أو `DROP ... CASCADE` أو إعادة تسمية جداول مستخدمة على قاعدة تحوي بيانات حقيقية دون نسخة احتياطية وخطة ترحيل معتمدة. لا تعني هذه الوثيقة أن الأكواد في الفروع الثلاثة قد توحدت فعليًا.

## قائمة مراجعة نهائية لمسؤول قاعدة البيانات

- [ ] الجداول الـ28 بأسمائها المعتمدة، دون الجداول القديمة المتعارضة.
- [ ] `users.user_id` هو المفتاح المرجعي في كل FK إلى المستخدم.
- [ ] `pro_profiles` و`projects` و`offers` و`admin_records` بالأسماء النهائية.
- [ ] `account_status` يحوي `pending_approval` ولا يحوي `pending`.
- [ ] `governorates` و`directorates` منفصلان، وFK المركب يرفض المديرية التابعة لمحافظة أخرى في المشاريع/مناطق التغطية.
- [ ] مشروع: العنوان والوصف والتصنيف الجديد والعنوان التفصيلي؛ طلب: العنوان، المالك والفئة مع FK المركبة، الموقع موروث، قواعد direct/published.
- [ ] سجل الإدارة بالحقول R2 وsnapshots منتقاة، منع UPDATE/DELETE/TRUNCATE لحساب التطبيق، توافق الإجراء مع الهدف.
- [ ] تسجيل المالك `active` والمهني `pending_approval`، والسماح باستكمال الملف ومنع العرض قبل التوثيق.
- [ ] القيود الخمسة `UNIQUE` وقيود `CHECK` و`ON DELETE RESTRICT` تعمل.
- [ ] الفهارس الخمسة بالتعريف المعدّل وفهرس المشاريع الجغرافي.
- [ ] Triggers الحوكمة والتقييم وتغيير النطاق تعمل.
- [ ] Seeders تدرج 4 فئات و16 خدمة و6 محافظات و27 مديرية دون تكرار.
- [ ] ملفات SQL مطابقة لـLaravel Migrations، مع توثيق أي اختلاف لم يُحسم.
- [ ] اختبارات ناجحة على قاعدة منفصلة، وPR للمراجعة قبل الدمج.


## مرجع التكامل R2

[عقد API V1](./API_CONTRACT_V1.md) هو مرجع الحقول ومسارات Laravel وFlutter؛ [خطة توحيد التنفيذ](./BACKEND_LARAVEL_ROADMAP.md) توضح مراحل الترحيل ومسؤولية كل عضو. [التوصيات غير المعتمدة](./ARCHITECTURE_REVIEW_R2.md) لا تغير عدد الجداول دون موافقة الفريق. هذه الوثيقة تخطيط فقط؛ لم تُنفذ Migrations أو SQL أو اختبارات جديدة في تحديث التوثيق.
