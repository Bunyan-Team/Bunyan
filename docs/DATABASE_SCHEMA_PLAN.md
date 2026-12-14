# الدليل الهندسي الكامل لقاعدة بيانات «بُنيان» (`PostgreSQL`) — المهمة `#4`

هذا المرجع مخصّص لمهندس قاعدة البيانات (**`@ahmedobeed339-cmyk`** — **Issue `#4`**) على الفرع **`database`**.
تم توحيد جميع المعرّفات النصية والكيانات والحالات بحيث تتطابق بنسبة **100%** مع شاشات `Flutter` المنفّذة والمخططة (`01–14`) ومتطلبات `Laravel` ولوحة الإدارة.

---

## المبادئ والقواعد الهندسية الإلزامية (`PostgreSQL`)
1. **منع الحذف العشوائي للسجلات التعاقدية والمالية:** تطبيق `ON DELETE RESTRICT` على العقود والعروض والطلبات والمراحل وسجلات المراجعة، والاعتماد على `status` أو `deleted_at` (حيث يسمح المنطق) لحفظ السجل التاريخي.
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
    governorates ||--o{ directorates : "has"
    pro_profiles ||--o{ pro_services : "offers"
    services ||--o{ pro_services : "mapped"
    pro_profiles ||--o{ pro_service_areas : "covers"
    pro_profiles ||--o{ pro_portfolio_albums : "showcases"
    pro_portfolio_albums ||--o{ pro_portfolio_photos : "contains"
    projects ||--o{ service_requests : "groups"
    users ||--o{ service_requests : "creates"
    service_requests ||--o{ service_request_attachments : "attaches"
    service_requests ||--o{ request_scope_updates : "versions"
    service_requests ||--o{ conversations : "opens 1-to-1"
    conversations ||--o{ messages : "holds"
    service_requests ||--o{ offers : "receives"
    offers ||--o{ offer_milestones : "proposes"
    offers ||--o| contracts : "1-to-1"
    contracts ||--o{ contract_signatures : "signed by 2"
    contracts ||--o{ contract_events : "audits"
    contracts ||--o{ contract_stages : "executes"
    contract_stages ||--o{ stage_updates : "tracks 0-100"
    stage_updates ||--o{ stage_update_photos : "evidences"
    contracts ||--o{ change_agreements : "amends"
    contracts ||--o| reviews : "rated once"
    contracts ||--o{ disputes : "escalates"
```

---

## نطاق قاعدة البيانات المعتمد: `28` جدولاً

تم اعتماد الجداول الثمانية والعشرين المفصّلة في هذا الملف كنطاق الخطة المعمارية لقاعدة بيانات «بُنيان» على الفرع `database`، موزعة على أربع مجموعات:

| المجموعة | النطاق | عدد الجداول |
| :--- | :--- | ---: |
| 1 | الحسابات والثوابت والملف المهني | 10 |
| 2 | المشاريع وطلبات الخدمة والمحادثة السياقية | 6 |
| 3 | عروض الأسعار والعقود والتوقيع المزدوج | 5 |
| 4 | التنفيذ والاستلام والتعديلات والتقييم والإدارة | 7 |
| **الإجمالي المعتمد** | **قاعدة بيانات بُنيان** | **28** |

يُعتمد العدد `28` بدلاً من الإشارة السابقة إلى `22` عند توثيق نطاق العمل وقياس تغطية الجداول. اعتماد النطاق لا يعني اكتمال تنفيذ الجداول أو اجتياز اختبارات القيود والعلاقات والحوكمة؛ تُقيَّم حالة التنفيذ بصورة مستقلة.

---

## تفصيل الجداول الـ `28` موزعة على `4` مجموعات تنفيذية

### المجموعة 1: الحسابات والثوابت والملف المهني *(الأولوية القصوى — مطابقة للشاشات 01–07)*

| الجدول | الأعمدة والقيود الجوهرية | الملاحظات والتطابق مع Flutter |
| :--- | :--- | :--- |
| **`users`** | `id (PK), full_name, email (UNIQUE), password_hash, google_id (UNIQUE nullable), phone, system_role ('user'\|'admin'), account_status ('active'\|'suspended'), suspended_reason, suspended_at, timestamps` | أي مستخدم عادي يمكنه العمل كمالك، ويصبح مهنياً إذا أنشأ سجلاً في `pro_profiles`. |
| **`governorates`** | `id (VARCHAR PK), name_ar, sort_order` | المعرّفات الرسمية الثابتة المذكورة في الجدول المرجعي أدناه. |
| **`directorates`** | `id (VARCHAR PK), governorate_id (FK), name_ar, sort_order` | مرتبطة بالمحافظة بمعرّف ثابت مطابق لتطبيق Flutter. |
| **`categories`** | `id (VARCHAR PK), title_ar, image_key, sort_order` | الفئات الأربع الرسمية فقط: `engineering, contracting, craftsmen, materials`. |
| **`services`** | `id (SERIAL PK), category_id (FK), title_ar, is_active` | أنواع العمل الفرعية الـ 16 التابعة للفئات الأربع. |
| **`pro_profiles`** | `id (PK), user_id (UNIQUE FK), business_name, category_id (FK), business_phone, headquarters_text, founded_year (nullable), years_experience (INT), bio, verification_status ('draft'\|'pending_review'\|'needs_completion'\|'verified'), admin_review_note, identity_doc_path, contract_template_path, completed_projects_count (INT DEFAULT 0), avg_rating (NUMERIC(3,2) nullable), reviews_count (INT DEFAULT 0), verified_at, timestamps` | يعكس شاشة إعداد المهني `05` وملف الدليل `06–07`. |
| **`pro_services`** | `pro_profile_id (FK), service_id (FK), PRIMARY KEY (pro_profile_id, service_id)` | ربط المهني بأنواع العمل الفعلية التي يقدّمها. |
| **`pro_service_areas`** | `id (PK), pro_profile_id (FK), governorate_id (FK), directorate_id (FK nullable), covers_entire_governorate (BOOLEAN DEFAULT FALSE)` | **قيد CHECK مهم:** إما `covers_entire_governorate = true` (و`directorate_id IS NULL`) أو تحديد `directorate_id`. |
| **`pro_portfolio_albums`** | `id (PK), pro_profile_id (FK), title, location_label, service_id (FK nullable), summary, created_at` | ربط الألبوم بـ `service_id` يغذّي نقاط التوصية (`30%`). |
| **`pro_portfolio_photos`** | `id (PK), album_id (FK), file_path, sort_order` | صور ألبوم الأعمال المنفّذة. |

### المجموعة 2: المشاريع وطلبات الخدمة والمحادثة السياقية *(المحطة 3)*

| الجدول | الأعمدة والقيود الجوهرية | القواعد المنطقية |
| :--- | :--- | :--- |
| **`projects`** | `id (PK), owner_id (FK users), title, governorate_id (FK), directorate_id (FK), status ('active'\|'completed'\|'archived'), timestamps` | وعاء يجمع طلبات وعقود مشروع المالك الواحد (أو يُنشأ تلقائياً مع أول طلب). |
| **`service_requests`** | `id (PK), project_id (FK projects), owner_id (FK users), category_id (FK), service_id (FK), governorate_id (FK), directorate_id (FK), address_note, visibility ('direct'\|'published'), target_pro_id (FK nullable), description, quick_specs (JSONB DEFAULT '{}'), scope_version (INT DEFAULT 1), status ('open'\|'in_offers'\|'contracted'\|'closed'\|'cancelled'), timestamps` | يدعم ترقية الطلب المباشر (`direct` → `published`) على السجل نفسه دون فقدان المرفقات أو العروض. |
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
| **`admin_audit_logs`** | `id (PK), admin_user_id (FK), action_type, target_type, target_id, notes, created_at` | توثيق كل قرارات التوثيق والتعليق وإعادة التفعيل وحل الخلافات. |

---

## البيانات الأولية المرجعية الثابتة (`Required Seeders IDs`)

يجب مطابقة المعرّفات التالية حرفياً في جدولَي `categories` و`governorates` / `directorates` لضمان توافق تام مع `Flutter`:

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
- `idx_service_requests_matching ON service_requests (visibility, status, category_id, service_id, governorate_id, directorate_id)`
- `idx_offers_request ON offers (service_request_id, status)`
- `idx_contract_stages_order ON contract_stages (contract_id, sort_order)`
