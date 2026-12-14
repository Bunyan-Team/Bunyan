# خارطة عمل مطور الخلفية وواجهات البرمجة (`Laravel 13 + Sanctum + PostgreSQL 18.2`) — المهمة `#1`

> [!IMPORTANT]
> تم تحديث هذه الخارطة لتتطابق 100% مع كود `Laravel 13` المنفّذ في فرع `backend` ومع الوثيقة الموحّدة [`UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md`](./UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md) و[`DATABASE_SCHEMA_PLAN.md`](./DATABASE_SCHEMA_PLAN.md).

هذا الدليل مخصّص لمطوّر الـ Backend (`@engmalsayedit-rgb` — **Issue `#1`**). جميع الواجهات الرسومية — بما فيها **لوحة مدير النظام (`Flutter Web Admin`)** — تُبنى في فرع `frontend` بـ `Flutter`، ويقتصر دور الـ Backend على تقديم **`RESTful JSON APIs`** ومنطق الحماية والصلاحيات (`403 Forbidden`) ضمن غلاف **`ApiResponse`** الموحّد (`{ success, message, data, meta }`).

---

## المعمارية العامة وقواعد الأمان الحاكمة
- **الحزمة التقنية:** `PHP 8.3` + `Laravel 13` + `PostgreSQL 18.2` + `Laravel Sanctum`.
- **الغلاف القياسي (`ApiResponse`):** إرجاع `success`, `message`, `data`, `meta` للنجاح؛ و`success: false`, `message`, `error_code`, `errors` للأخطاء.
- **مفاتيح الكيانات الرسمية:** `user_id`, `location_id`, `owner_id`, `provider_id`, `record_id`, `project_id`, `request_id`, `offer_id`, `contract_id`, `stage_id`, `conversation_id`, `message_id`.
- **تخزين الملفات الخاصة (`Private Disk`):** الهوية/الترخيص، صيغة عقد المهني `PDF`، مرفقات الطلبات، والعقود الموقّعة تُحفظ خارج `public/` وتُخدم عبر `Policies` تُرجع **`403 Forbidden`** لغير المخوّلين.
- **الفئات الرسمية (`category_code`):** `engineering`, `contracting`, `craftsmen` *(وليس `crafts`)*, `materials`.

---

## خطة التنفيذ المحدّثة على `4` دفعات متوازية (`Sprints`)

### الدفعة 1: التأسيس، الحوكمة، المصادقة، والثوابت *(أُنجز الجزء أ — يُستكمل الجزء ب)*

1. **الجزء (أ) المنجز فعلياً في `backend`:**
   - هجرات الجداول الأساسية + `5` PostgreSQL Triggers + `ApiResponse` + `UserResource` + `BunyanSeeder` (`27` موقعاً + حساب `admin@bunyan.ye`).
   - مسارات: `GET /v1/health`, `GET /v1/lookups/locations`, `GET /v1/lookups/categories`, `POST /v1/auth/register`, `POST /v1/auth/login`, `GET /v1/auth/me`, `POST /v1/auth/logout`.
2. **الجزء (ب) والتعديلات التوحيدية المطلوبة الآن:**
   - **تفعيل المالك فوراً:** حساب `system_role = 'owner'` يصبح `account_status = 'active'` مباشرة عند التسجيل مع `owners.identity_number NULLABLE` حتى مرحلة توقيع العقد.
   - **إصلاح Deadlock المهني في Trigger `trg_enforce_service_provider_rules`:** السماح بإنشاء وتحديث سجل `service_providers` أثناء `users.account_status IN ('pending_approval', 'active')` مع إضافة أعمدة `business_name`, `category_code`, `verification_status` (`draft|pending_review|needs_completion|verified`), وبقاء `can_submit_bids = false` حتى قرار الإدارة.
   - إضافة `governorate_slug` و`directorate_slug` لجدول `locations` ومسار `GET /v1/lookups/locations`.
   - استكمال مسارات الحساب: `POST /v1/auth/google`, `POST /v1/auth/complete-profile`, `PATCH /v1/auth/profile`, `POST /v1/auth/password`, `POST /v1/auth/forgot-password`, `POST /v1/auth/reset-password`.
   - تحديث أمثلة `backend/AUTH_API.md` لتعكس `UserResource` الفعلي (`user_id`, `system_role`, `data.user`).

---

### الدفعة 2: الملف المهني، لوحة المدير (`/api/v1/admin/*`)، والدليل ومحرك التوصية
1. **إضافة الجداول التابعة للمهني:** `provider_services`, `provider_service_areas`, `provider_portfolio_albums`, `provider_portfolio_photos`.
2. **مسارات إعداد ملف المهني (`/api/v1/pro/*` — محمية بـ `auth:sanctum` و`system_role = provider`):**
   - `GET /v1/pro/profile` & `PUT /v1/pro/profile` (تحديث `business_name`, `category_code`, `provider_type`, `provider_services`, `provider_service_areas`).
   - `POST /v1/pro/profile/documents` (رفع الهوية/الترخيص + عقد العمل `PDF` إلى Private Disk).
   - `POST /v1/pro/profile/submit-verification` (تحويل `verification_status` إلى `pending_review`).
   - `POST /v1/pro/portfolio/albums` (إدارة الألبومات والصور).
3. **الدليل العام ومحرك التوصية الموزون (`100` نقطة):**
   - `GET /v1/pros`: فلاتر `q, governorate_slug, directorate_slug, location_id, category_code, work_type, verified_only, min_rating, with_portfolio`.
   - مطابقة جغرافية عبر `provider_service_areas` (`covers_entire_city = true` أو `location_id` مطابق) + نقاط التوصية (`30` أعمال مماثلة، `30` تقييم بايزي + توازن البدء البارد `15/30`، `20` ملاءمة جغرافية، `20` خبرة وسرعة استجابة) + إرجاع `match_reasons`.
   - `GET /v1/pros/{providerId}`: إرجاع الملف العام والألبومات والتقييمات مع إخفاء المستندات الخاصة.
4. **مسارات مدير النظام (`/api/v1/admin/*` — `auth:sanctum` + `admin` middleware + `administrative_records`):**
   - `GET /v1/admin/verifications`, `POST /v1/admin/verifications/{providerId}/approve` (يفعّل `users.account_status = 'active'` + `verification_status = 'verified'` + `can_submit_bids = true`), `POST /v1/admin/verifications/{providerId}/request-completion`.
   - `GET /v1/admin/users`, `POST /v1/admin/users/{userId}/suspend`, `POST /v1/admin/users/{userId}/reactivate`.
   - `GET /v1/admin/disputes`, `POST /v1/admin/disputes/{disputeId}/resolve`, `GET /v1/admin/audit-logs`.

---

### الدفعة 3: المشاريع، الطلبات، إدارة الفرص (`Houzz Pro CRM`)، والمحادثات `1-to-1` *(المحطة 3)*
1. **المشاريع والطلبات:**
   - `GET /v1/projects`, `POST /v1/projects`.
   - `POST /v1/requests` (`visibility = direct | published`, `category_code`, `service_type`, `address_note`, `quick_specs`), و`GET /v1/requests/{requestId}` (محمي بالمالك أو المهني المخوّل فقط — `403` لغيرهم).
   - `POST /v1/requests/{requestId}/publish`: ترقية الطلب المباشر إلى منشور على نفس الـ `request_id` دون فقدان السجل.
   - `POST /v1/requests/{requestId}/scope-clarifications`: رفع `scope_version` وتحويل العروض السابقة تلقائياً إلى `needs_reconfirmation`.
2. **مساحة المهني وإدارة الفرص (`provider_lead_states` + `Houzz Pro CRM`):**
   - `GET /v1/pro/leads` (مع فلاتر `stage`, `visibility`, `q`).
   - `PATCH /v1/pro/leads/{requestId}/stage` (`new_lead | contacted | site_visit_scheduled | estimate_sent | won | archived`).
   - `POST /v1/pro/leads/{requestId}/notes` & `DELETE /v1/pro/leads/{requestId}/notes/{index}` (ملاحظات خاصة بالمهني لا تظهر للمالك).
   - `POST /v1/pro/leads/{requestId}/files` (مرفقات مشتركة للمحادثة/الفرصة).
3. **صندوق الرسائل الشامل والمحادثة المعزولة `1-to-1`:**
   - `GET /v1/conversations` (يرجع كل محادثات المستخدم المعزولة بصيغة `1-to-1` مع عدد غير المقروء `unread_count`).
   - `GET / POST /v1/requests/{requestId}/conversations/{providerId}/messages` + `POST .../read` (تحديث `messages.read_at`).

---

### الدفعة 4: العروض الاحترافية (`service_offers`)، العقود، التنفيذ، والتقييم *(المحطتان 4 و5)*
1. **العروض والقوالب (`M01/M10/M12/L18`):**
   - `POST /v1/requests/{requestId}/offers` & `PUT /v1/offers/{offerId}` & `GET /v1/requests/{requestId}/offers`.
   - دعم: `pricing_type (lump_sum|itemized)`, `coverage_type`, `line_items_json`, `discount_amount`, `validity_days`, `duration_days`, `show_unit_breakdown_to_owner`, `milestones_json`، وحجب `status = 'draft'` تماماً عن استعلامات المالك.
   - `POST /v1/requests/{requestId}/offers/mark-viewed` (تحديث `viewed_by_owner_at`).
   - `POST /v1/offers/{offerId}/decline` (`status = 'rejected'` مع `rejection_reason` إلزامي).
   - `POST /v1/offers/{offerId}/accept` (ينشئ العقد `Idempotent` في `contracts` ويعطل القبول إذا كان `scope_version_at_submit < request.scope_version`).
2. **العقود والتوقيع المزدوج والمراحل والتقييم:**
   - `GET /v1/contracts/{contractId}` & `POST /v1/contracts/{contractId}/sign` (توليد `PDF` نهائي + بصمة `SHA-256` + توليد صفوف `project_stages`).
   - `POST /v1/stages/{stageId}/updates` (`0–100%`) & `POST /v1/stages/{stageId}/handover` (`accept` | `request_correction`).
   - `POST /v1/contracts/{contractId}/change-agreements` & `.../approve`.
   - `POST /v1/contracts/{contractId}/close` | `.../terminate` | `.../dispute`.
   - `POST /v1/contracts/{contractId}/reviews` & `POST /v1/reviews/{reviewId}/reply`.
