# الدليل الهندسي الموحّد لقاعدة بيانات «بُنيان» (`PostgreSQL 18.2`) — المهمة `#4`

> [!IMPORTANT]
> **تحديث التوحيد المعتمد:** هذا المخطط موحّد بالكامل بين **Migrations الـ Backend** (`Laravel 13` — `backend/`)، و**ملفات PostgreSQL** (`database/`)، و**تطبيق Flutter** (`frontend/`). راجع المرجع الحاكم [`UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md`](./UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md) لتفاصيل الحوكمة وأسماء الـ APIs.

هذا المرجع مخصّص لمهندس قاعدة البيانات (**`@ahmedobeed339-cmyk`** — **Issue `#4`**) على الفرع **`database`** ولمطوّر الخلفية (**`@engmalsayedit-rgb`** — **Issue `#1`**) على الفرع **`backend`**.

---

## المبادئ والقواعد الهندسية الإلزامية (`PostgreSQL`)
1. **المفاتيح الأساسية الصريحة (`Explicit Entity PKs`):** نعتمد مسميات المفاتيح المعتمدة في الـ Governance Schema: `user_id`, `location_id`, `owner_id`, `provider_id`, `record_id`, `project_id`, `request_id`, `offer_id`, `contract_id`, `stage_id`, `update_id`, `conversation_id`, `message_id`, `review_id`.
2. **الحوكمة عبر Triggers وتفادي الـ Deadlock:**
   - تطبيع البريد (`LOWER(trim(email))`) وتصفير `status_reason` عند التفعيل ومنع تغيير `system_role` عند وجود ملف فرعي.
   - مزامنة تعليق/رفض المستخدم مع صلاحيات المالك ومقدم الخدمة تلقائياً (`can_publish_projects = false` / `can_submit_bids = false`).
   - **قاعدة المالك والمهني:**
     - المالك (`system_role = 'owner'`) يتفعّل `active` مباشرة عند التسجيل وعمود `owners.identity_number` يكون **`NULLABLE`** حتى التعاقد.
     - المهني (`system_role = 'provider'`) يُسمح بإنشاء/تحديث سجله في `service_providers` وجداوله التابعة أثناء `users.account_status IN ('pending_approval', 'active')` بينما يبقى `can_submit_bids = false` و`verification_status IN ('draft', 'pending_review', 'needs_completion')` إلى أن تصدر الإدارة موافقتها (`verified` + `active` + `can_submit_bids = true`).
   - **سجل إداري غير قابل للتعديل:** منع `UPDATE`/`DELETE` على `administrative_records` والتحقق من كون المنفّذ مديراً نشطاً.
3. **السلامة المرجعية والمنطقية (`ON DELETE RESTRICT` + `UNIQUE`):**
   - `UNIQUE(user_id)` في `owners` و`service_providers` مع منع وجود نفس `user_id` في الجدولين معاً.
   - `UNIQUE(request_id, provider_id)` في `conversations` لضمان سرية المحادثة `1-to-1`.
   - `UNIQUE(offer_id)` في `contracts` و`UNIQUE(contract_id)` في `reviews`.
4. **الدقة المالية والملفات الخاصة:** `NUMERIC(14,2)` للمبالغ، العملات الصريحة (`YER`, `SAR`, `USD`)، وتخزين الهوية وعقد المهني `PDF` ومرفقات العقود في مسارات خاصة (`403` لغير المخوّل).

---

## مخطط الكيانات والعلاقات (`Core ERD — 21 Unified Tables`)

```mermaid
erDiagram
    users ||--o| owners : "optional owner profile"
    users ||--o| service_providers : "optional pro profile"
    users ||--o{ administrative_records : "audited by admin"
    locations ||--o{ owners : "locates"
    locations ||--o{ service_providers : "hq location"
    service_providers ||--o{ provider_services : "offers"
    service_providers ||--o{ provider_service_areas : "covers"
    service_providers ||--o{ provider_portfolio_albums : "showcases"
    provider_portfolio_albums ||--o{ provider_portfolio_photos : "contains"
    owners ||--o{ construction_projects : "owns"
    construction_projects ||--o{ service_requests : "groups"
    construction_projects ||--o{ project_files : "stores"
    service_requests ||--o{ request_scope_updates : "versions"
    service_requests ||--o{ provider_lead_states : "crm & private notes"
    service_providers ||--o{ provider_lead_states : "tracks"
    service_requests ||--o{ conversations : "opens 1-to-1"
    conversations ||--o{ messages : "holds"
    messages ||--o{ message_attachments : "attaches"
    service_requests ||--o{ service_offers : "receives"
    service_offers ||--o| contracts : "1-to-1"
    contracts ||--o{ project_stages : "executes"
    project_stages ||--o{ stage_updates : "tracks 0-100"
    contracts ||--o{ change_agreements : "amends"
    contracts ||--o| reviews : "rated once"
    contracts ||--o{ disputes : "escalates"
```

---

## تفصيل الجداول الموحّدة الـ `21` موزعة على `4` مجموعات تنفيذية

### المجموعة 1: الحوكمة، المواقع، والملف المهني *(تخدم الشاشات 01–07 والإدارة)*

| الجدول | الأعمدة والقيود الجوهرية | الملاحظات والتوحيد |
| :--- | :--- | :--- |
| **`locations`** | `location_id (PK IDENTITY)`, `country`, `city`, `area`, `governorate_slug (VARCHAR 50)`, `directorate_slug (VARCHAR 50)`, `latitude`, `longitude` | يحتوي المواقع الـ 27 المعتمدة + `slugs` المطابقة لـ Flutter. |
| **`users`** | `user_id (PK IDENTITY)`, `full_name`, `email (UNIQUE lower idx)`, `password_hash (NULLABLE)`, `google_id (UNIQUE NULLABLE)`, `phone (UNIQUE CHECK ^\+?[0-9]{7,20}$)`, `avatar_url`, `system_role ('admin'\|'owner'\|'provider')`, `account_status ('pending_approval'\|'active'\|'rejected'\|'suspended')`, `approved_by (FK users)`, `approved_at`, `status_reason`, `email_verified_at`, `terms_accepted_at`, `last_login_at`, timestamps | قيد `chk_users_auth_method` يضمن وجود كلمة مرور أو Google ID؛ `status_reason` إلزامي عند `rejected`/`suspended`. |
| **`owners`** | `owner_id (PK IDENTITY)`, `user_id (UNIQUE FK users)`, `location_id (NULLABLE FK locations)`, `owner_type ('residential'\|'commercial'\|'industrial'\|'renovation'\|'infrastructure')`, `identity_number (VARCHAR 30 UNIQUE NULLABLE)`, `secondary_phone`, `can_publish_projects (DEFAULT true)`, `max_active_projects (1..20)`, timestamps | `identity_number` و`location_id` اختياريان عند بدء التصفح ويُستكملان عند إرسال الطلب أو التعاقد. |
| **`service_providers`** | `provider_id (PK IDENTITY)`, `user_id (UNIQUE FK users)`, `location_id (FK locations)`, `business_name (VARCHAR 180)`, `category_code ('engineering'\|'contracting'\|'craftsmen'\|'materials')`, `provider_type ('contractor'\|'engineer'\|'engineering_office'\|'technician'\|'supplier')`, `specialization`, `license_number (UNIQUE)`, `experience_years (0..70)`, `description`, `identity_doc_path`, `contract_template_file`, `verification_status ('draft'\|'pending_review'\|'needs_completion'\|'verified')`, `availability_status ('available'\|'busy'\|'unavailable')`, `can_submit_bids (BOOLEAN DEFAULT false)`, `average_rating`, `total_reviews`, `verified_at`, timestamps | يُسمح بإنشائه أثناء `pending_approval` ليتمكن المهني من رفع ملفه للإدارة، ويُفعل `can_submit_bids = true` عند الاعتماد. |
| **`provider_services`** | `provider_service_id (PK)`, `provider_id (FK service_providers)`, `service_name (VARCHAR 150)`, `UNIQUE(provider_id, service_name)` | يربط المهني بقائمة خدماته المتعددة ضمن الفئة. |
| **`provider_service_areas`** | `area_id (PK)`, `provider_id (FK service_providers)`, `city (VARCHAR 100)`, `governorate_slug (VARCHAR 50)`, `location_id (NULLABLE FK locations)`, `covers_entire_city (BOOLEAN DEFAULT false)` | قيد CHECK: إما `covers_entire_city = true` (و`location_id IS NULL`) أو تحديد `location_id` للمديرية. |
| **`provider_portfolio_albums`** & **`provider_portfolio_photos`** | `album_id (PK)`, `provider_id (FK)`, `title`, `location_label`, `work_type`, `summary`, `created_at` ← `photo_id (PK)`, `album_id (FK)`, `file_path`, `sort_order` | ربط الألبوم بـ `work_type` يغذّي نقاط التوصية (`30%`). |
| **`administrative_records`** | `record_id (PK IDENTITY)`, `admin_user_id (FK users)`, `record_type ('user_approval'\|'user_rejection'\|'user_suspension'\|'user_reactivation'\|'project_review'\|'contract_audit'\|'dispute_resolution'\|'system_note')`, `related_entity_type ('user'\|'owner'\|'provider'\|'project'\|'contract'\|'dispute')`, `related_entity_id`, `notes (>= 5 chars)`, `created_at` | سجل تدقيق محمي بـ Trigger يمنع `UPDATE` و`DELETE`. |

### المجموعة 2: المشاريع، الطلبات، الفرص (`CRM`)، والمحادثات `1-to-1` *(المحطة 3)*

| الجدول | الأعمدة والقيود الجوهرية | القواعد المنطقية |
| :--- | :--- | :--- |
| **`construction_projects`** | `project_id (PK)`, `owner_id (FK owners)`, `location_id (NULLABLE FK locations)`, `name (VARCHAR 180)`, `description`, `status ('active'\|'completed'\|'archived'\|'cancelled')`, timestamps | وعاء يجمع طلبات وعقود مشروع المالك الواحد. |
| **`service_requests`** | `request_id (PK)`, `project_id (FK construction_projects)`, `target_provider_id (NULLABLE FK service_providers)`, `visibility ('direct'\|'published')`, `category_code`, `service_type`, `address_note`, `description`, `quick_specs (JSONB DEFAULT '{}')`, `scope_version (INT >= 1 DEFAULT 1)`, `status ('open'\|'in_offers'\|'contracted'\|'closed'\|'cancelled')`, timestamps | يدعم ترقية `direct` ← `published` على السجل نفسه وقفل العروض عند زيادة `scope_version`. |
| **`project_files`** & **`request_scope_updates`** | `file_id (PK)`, `project_id (FK)`, `request_id (NULLABLE FK)`, `file_name`, `file_url`, `uploaded_at` + `scope_update_id (PK)`, `request_id (FK)`, `version_number`, `added_note`, `source_message_id (NULLABLE)`, `created_at` | حفظ المرفقات في القرص الخاص وتوثيق كل تحديث لنطاق الطلب. |
| **`provider_lead_states`** | `request_id (FK service_requests)`, `provider_id (FK service_providers)`, `stage ('new_lead'\|'contacted'\|'site_visit_scheduled'\|'estimate_sent'\|'won'\|'archived')`, `private_notes (JSONB DEFAULT '[]')`, `shared_files (JSONB DEFAULT '[]')`, `PRIMARY KEY(request_id, provider_id)`, timestamps | يخزّن خط متابعة Houzz Pro (`ProLeadStage`) والملاحظات الخاصة بالمهني التي لا يراها المالك. |
| **`conversations`**, **`messages`**, **`message_attachments`** | `conversation_id (PK)`, `owner_id (FK)`, `provider_id (FK)`, `context_type ('request'\|'project'\|'contract')`, `project_id`, `request_id`, `contract_id`, `UNIQUE(request_id, provider_id)` ← `message_id (PK)`, `conversation_id (FK)`, `sender_user_id (FK)`, `content`, `offer_id (NULLABLE FK service_offers)`, `is_system_scope_notice (BOOLEAN DEFAULT false)`, `read_at (TIMESTAMPTZ NULL)`, `sent_at` ← `attachment_id (PK)`, `message_id (FK)`, `file_name`, `file_url` | يضمن العزل الكامل `1-to-1` وشارات عدم القراءة وحالة التسليم (`✓`/`✓✓`). |

### المجموعة 3: عروض الأسعار الاحترافية والعقود المدمجة *(المحطة 4)*

| الجدول | الأعمدة والقيود الجوهرية | القواعد المنطقية |
| :--- | :--- | :--- |
| **`service_offers`** | `offer_id (PK)`, `request_id (FK)`, `provider_id (FK)`, `scope_version_at_submit (INT)`, `pricing_type ('lump_sum'\|'itemized')`, `coverage_type ('labor_only'\|'labor_and_materials'\|'design_and_supervision')`, `currency ('YER'\|'SAR'\|'USD')`, `lump_sum_amount (NUMERIC 14,2 DEFAULT 0)`, `line_items_json (JSONB DEFAULT '[]')`, `discount_amount (NUMERIC 14,2 DEFAULT 0)`, `price (NUMERIC 14,2)`, `duration_days (INT)`, `validity_days (INT DEFAULT 15)`, `show_unit_breakdown_to_owner (BOOLEAN DEFAULT true)`, `description`, `exclusions`, `milestones_json (JSONB DEFAULT '[]')`, `status ('draft'\|'sent'\|'needs_reconfirmation'\|'accepted'\|'rejected'\|'withdrawn')`, `rejection_reason (TEXT NULL)`, `viewed_by_owner_at (TIMESTAMPTZ NULL)`, timestamps | يدعم المسودات المخفية عن المالك، البنود التفصيلية المتعددة، الخصم، الصلاحية، وإشعار الاطلاع وسبب الرفض. |
| **`contracts`** | `contract_id (PK)`, `offer_id (UNIQUE FK service_offers)`, `contract_number (UNIQUE)`, `status ('pending_both_signatures'\|'awaiting_counterparty_signature'\|'active'\|'completed'\|'mutually_terminated'\|'disputed')`, `start_date`, `end_date`, `owner_approved`, `provider_approved`, `owner_signature`, `provider_signature`, `owner_signed_at`, `provider_signed_at`, `contract_file`, `document_sha256`, timestamps | `UNIQUE(offer_id)` يضمن إنشاء عقد واحد فقط للعرض المقبول مع توليد `PDF` مختوم بـ `SHA-256`. |

### المجموعة 4: التنفيذ، الاستلام، التعديل، التقييم، والنزاعات *(المحطة 5)*

| الجدول | الأعمدة والقيود الجوهرية | القواعد المنطقية |
| :--- | :--- | :--- |
| **`project_stages`** | `stage_id (PK)`, `contract_id (FK)`, `name`, `status ('pending'\|'in_progress'\|'awaiting_handover'\|'correction_requested'\|'accepted')`, `progress (0..100)`, `sequence_no`, `correction_notes`, `accepted_at`, `UNIQUE(contract_id, sequence_no)`, timestamps | تتولد آلياً من `milestones_json` عند تفعيل العقد. |
| **`stage_updates`** | `update_id (PK)`, `stage_id (FK)`, `provider_id (FK)`, `progress (0..100)`, `report`, `file_url`, `created_at` | توثيق نسب الإنجاز الميدانية بالصور والتقارير المؤرخة. |
| **`change_agreements`** | `agreement_id (PK)`, `contract_id (FK)`, `sequence_number`, `requested_by_user_id (FK users)`, `reason`, `scope_delta`, `price_delta (NUMERIC 14,2)`, `duration_delta_days (INT)`, `status ('pending_counterparty'\|'approved'\|'rejected')`, `owner_approved_at`, `provider_approved_at`, timestamps | ملحق تغيير مستقل لا يعدّل بنود العقد الأصلي إلا بعد موافقة الطرفين. |
| **`reviews`** | `review_id (PK)`, `contract_id (UNIQUE FK)`, `owner_id (FK)`, `provider_id (FK)`, `rating (1..5)`, `comment`, `pro_reply`, `created_at` | تقييم واحد موثّق لكل عقد مع رد رسمي واحد للمهني. |
| **`disputes`** | `dispute_id (PK)`, `contract_id (FK)`, `opened_by_user_id (FK)`, `reason`, `status ('open'\|'under_review'\|'resolved')`, `resolution_notes`, `resolved_by_admin_id (NULLABLE FK)`, `resolved_at`, timestamps | رفع الخلافات للإدارة وتوثيق القرار النهائي في `administrative_records`. |

---

## البيانات الأولية المرجعية الثابتة (`Required Seeders IDs`)

1. **الفئات الأربع (`categories` / `category_code`):**
   - `engineering` — `هندسة ومكاتب هندسية`
   - `contracting` — `مقاولات وشركات`
   - `craftsmen` — `حرفيون`
   - `materials` — `توريد مواد`
2. **المحافظات والمديريات الـ `27` في `locations` (`governorate_slug` / `directorate_slug`):**
   - `amanat_alasimah` (`أمانة العاصمة`): `sabain`, `maeen`, `wahdah`, `safiyah`, `thawrah`, `tahrir`, `azal`, `shuub`, `old_sanaa`, `bani_alharith`.
   - `sanaa_gov` (`محافظة صنعاء`): `sanhan`, `hamdan`, `bani_matar`, `arhab`.
   - `aden` (`عدن`): `khormaksar`, `mansoora`, `sheikh_othman`, `crater`.
   - `taiz` (`تعز`): `qahirah`, `mudhaffar`, `salah`.
   - `ibb` (`إب`): `dhihar`, `mashannah`, `jiblah`.
   - `hadhramaut` (`حضرموت`): `mukalla`, `seiyun`, `tarim`.
