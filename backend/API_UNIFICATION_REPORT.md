# تقرير توحيد Laravel API وJSON مع المخطط R2 — 2026-12-22 (Issue #1)

**المسؤول:** @engmalsayedit-rgb. هذا تقرير فحص الملفات على GitHub وتخطيط الترحيل، وليس تقرير تشغيل اختبارات أو إعلان اكتمال. [العقد الموحد الكامل](../docs/API_CONTRACT_V1.md) · [28 جدولًا](../docs/DATABASE_SCHEMA_PLAN.md) · [خارطة التنفيذ](../docs/BACKEND_LARAVEL_ROADMAP.md).

## 1. نتائج مراجعة التنفيذ (قراءة كود فقط)
عند مراجعته، كان رأس backend `52cb34fdaf52f77d28545de1082fe1f9d13bfd66`، وتحتوي Migrations النطاق القديم (16 جدولًا وظيفيًا)؛ migrations للبنية مثل sessions/cache/jobs/tokens منفصلة ولا تدخل في عدد 28. ملف SQL فرع database كان يحتوي 15 تعريف جدول نطاق. لم تُفحص قاعدة مستخدم محلية أو تُشغّل الهجرات.

| مصدر في backend | الواقع المرصود | المطلوب |
|---|---|---|
| [routes/api.php](./routes/api.php) | 7 تعريفات مسارات: health، مراجع locations/categories، register/login/me/logout | توحيد المسارات وإضافة الباقي تدريجيًا كما بالعقد |
| [AuthController](./app/Http/Controllers/Api/V1/AuthController.php) | register يضع الجميع pending_approval؛ role owner افتراضي؛ token account:read فقط للمعلق | owner active، provider pending يستطيع إعداد ملفه، اختيار الدور صريح؛ لا admin عام، role غير قابل للتغيير؛ صلاحية token+Policy |
| [UserResource](./app/Http/Resources/UserResource.php) | Owner/ServiceProvider، profile وprovider_id/location_id، rejection_reason، has_profile، user_id رقمي | pro_profile أو null، id strings، status_reason وpermissions محسوبة، لا owner profile/حقول حساسة |
| [ApiResponse](./app/Traits/ApiResponse.php) | success/message/data/meta؛ error_code lowercase، errors nullable، meta.current_page | نجاح كما هو، meta.page، خطأ code uppercase وerrors object؛ فترة توافق مُنسّقة |
| [Migrations](./database/migrations/) | locations/owners/service_providers/administrative_records/construction_projects/service_offers/project_stages وغيرها | انتقال آمن إلى 28 ومراجعة العلاقات والـFK والـCHECK والـTrigger مع Database |
| [Models](./app/Models/) | User، Owner، ServiceProvider، Location، AdministrativeRecord | User.user_id وProProfile/Project/ServiceRequest/Offer/Contract/AdminRecord...؛ إزالة الاعتماد على النماذج القديمة بعد الترحيل |
| [Feature tests](./tests/Feature/) | اختبارات CoreGovernanceSchemaTest وEmailAuthApiTest على المخطط القديم | تعديلها وإضافة اختبارات ربط V1 وPostgreSQL R2؛ لا ننسب نتائج سابقة للمخطط الجديد |

## 2. المسارات الفعلية مقابل عقد V1
جميع المسارات التالية تبدأ من /api/v1. المسار المذكور كهدف لا يعني أنه يعمل الآن.

| الحالي في routes/api.php | المستهدف | القرار |
|---|---|---|
| GET /health | GET /health | تثبيت الغلاف؛ 503 عند تعذر الاتصال |
| GET /lookups/locations | GET /governorates + GET /governorates/{id}/directorates | الموقع مرجع مستقل؛ القديم مؤقت فقط حتى ترحيل Flutter |
| GET /lookups/categories | GET /lookups/categories + GET /lookups/categories/{id}/services | category_id/service_id مطابقان |
| POST /auth/register | POST /auth/register | owner active، provider pending، admin رفض |
| POST /auth/login | POST /auth/login | UserResource R2 / صلاحيات |
| GET /auth/me | GET /auth/me | اسم موجود، data.user؛ /me بديل مؤقت فقط إن لزم |
| POST /auth/logout | POST /auth/logout | نجاح data:null وإلغاء الجلسة |
| غير موجود | POST /auth/google /forgot-password /reset-password؛ PATCH /auth/profile | تحقق Google وربط آمن وتثبيت الدور |
| غير موجود | GET/PUT /pro/profile؛ documents؛ submit-verification؛ /pro/portfolio/albums؛ /pros | ملف مهني ودليل وتوثيق |
| غير موجود | GET/POST /projects؛ PATCH /projects/{id}؛ complete/archive | حقول project_type والموقع |
| غير موجود | POST /projects/{id}/service-requests؛ GET /service-requests/{id}؛ publish/scope-clarifications/attachments/cancel/recommendations؛ GET /pro/leads | موقع موروث؛ owner_id من التوكن؛ category/service check |
| غير موجود | POST /service-requests/{id}/conversations؛ GET/POST /conversations/{id}/messages | 1-to-1 |
| غير موجود | GET/POST /service-requests/{id}/offers؛ PUT /offers/{id}؛ reconfirm/withdraw/accept | قفل scope + idempotency |
| غير موجود | /contracts/{id}، sign/document/stages، /stages/{id}/updates/handover، change-agreements/respond، close/terminate/disputes/reviews | دورة العقد والتوقيع والإغلاق |
| غير موجود | /admin/verifications, /admin/providers/{id}/approve/reject/request-completion, /admin/users/{id}/suspend/reactivate, /admin/disputes/{id}/resolve, /admin/audit-logs | admin-only، سجل immutable |
 
المرجع المفصل بالـHTTP method ومن يملك الصلاحية وbody وdata في [العقد الموحد `5](../docs/API_CONTRACT_V1.md#5-المسارات-المبدئية-المستهدفة-بدون-البادئة-apiv1). لا route أُضيف بكود في هذه المراجعة. لا نستخدم /requests أو /pro-profile أو /admin/verifications/{id}/approve كمسارات بديلة دائمة. لا نضيف جدول CRM.

## 3. التحويل في JSON
| legacy | R2 target |
|---|---|
| id المستخدم أو user_id رقم | user_id نص، PG BIGINT |
| role أو homeowner/professional (Dart UI label) | system_role: owner/provider/admin |
| profile.provider_id / profile (Owner أو ServiceProvider) | pro_profile.id / pro_profile أو null |
| owner_id مأخوذ من العميل | owner_id يُستنتج من session وproject |
| location_id / موقع داخل الطلب | governorate_id / directorate_id في project؛ location قراءة فقط في request |
| category_code/work_type | category_id/service_id |
| average_rating / total_reviews | avg_rating / reviews_count |
| rejection_reason/suspended_reason | status_reason المصرّح به في user؛ message/code في الخطأ |
| errors=null أو رسائل string | errors={} أو {field:[messages]} |
| error_code: validation_error | code: VALIDATION_ERROR |
| meta.current_page | meta.page |
| amount number | NUMERIC في PostgreSQL / decimal string في JSON |

### مثال نجاح me
```json
{
  "success": true,
  "message": "تم جلب بيانات الحساب",
  "data": {
    "user": {
      "user_id": "2",
      "full_name": "خالد علي",
      "email": "pro@example.test",
      "phone": "967771234567",
      "system_role": "provider",
      "account_status": "pending_approval",
      "status_reason": null,
      "has_password": true,
      "email_verified_at": null,
      "terms_accepted_at": "2026-12-22T08:00:00Z",
      "created_at": "2026-12-22T08:00:00Z",
      "pro_profile": {
        "id": "8",
        "business_name": "مكتب هندسي",
        "category_id": "engineering",
        "verification_status": "pending_review",
        "can_submit_bids": false,
        "avg_rating": 0,
        "reviews_count": 0,
        "completed_projects_count": 0
      },
      "permissions": {
        "can_create_projects": false,
        "can_edit_profile": true,
        "can_submit_bids": false
      }
    }
  },
  "meta": null
}
```
### Reject 403
```json
{
  "success": false,
  "message": "لم يتم اعتماد الملف المهني بعد",
  "code": "PROVIDER_NOT_VERIFIED",
  "errors": {}
}
```
### 422 مزاوجة فئة/خدمة
```json
{
  "success": false,
  "message": "بيانات الطلب غير متطابقة",
  "code": "VALIDATION_ERROR",
  "errors": {"service_id": ["الخدمة لا تتبع الفئة المختارة"]}
}
```
أمثلة إنشاء حساب ومشروع وطلب وعرض وتدقيق إداري كاملة في العقد. لا نكرر العقود في عدة ملفات؛ عدّل المصدر الموحد عند تغير الحقول.

## 4. التوصيات التفصيلية للمطور (تسلسل عمل وDefinition of Done)
1. جرد SQL/DB migrations قبل التنفيذ، أعد جدول mapping لكل عمود وPK/FK، خطط نقل البيانات القديمة: owners.user_id → projects.owner_id، service_providers → pro_profiles، locations → governorates/directorates، administrative_records → admin_records. mapping الأنواع/وثائق/المرفقات غير المطابقة مراجعة بشرية لا حذف أو تخمين.
2. تهيئة Laravel Modular Monolith Services/Policies/FormRequests/Resources/Enums؛ راجع User::$primaryKey, password_hash, morph map, relations, token abilities؛ لا تغيير تطبيق schema خارج Migrations. الهوية من token لا body.
3. نفّذ الموارد المتفق عليها مجموعة مجموعة (Auth ثم lookups ثم pro/admin ثم projects/requests ثم offers/contracts/execution). لكل route اكتب Request/Resource/Policy/Feature test؛ لا تُصدر إلى frontend قبل العقد.
4. حوكمة DB: constraints المركبة owner/category، CHECK direct/published، الموقع عبر join، lockForUpdate/transaction + unique partial constraint للقبول، append-only audit، إعادة حساب الإحصاءات مع قفل/تزامن. احتفظ بالتاريخ.
5. API R2 يحتاج تغييرات كاسرة (IDs, error_code→code, profile→pro_profile, location/route). أرسل fixtures وmapping لـFrontend، توافق بمحول لفترة انتقالية متفق عليها، حظر الاستعمال القديم عند الدمج. لا يُعطى Flutter token عام لتجاوز حالة الحساب.
6. اقترح OpenAPI 3.1 وإنتاج نماذج أو contract tests مشتركة بعد الموافقة، DTO fixtures في الاختبارات، فحص JSON types/null/date/status على الطرفين، اختبار مرفقات private storage وpermissions. لا يرسل النظام password_hash أو raw storage paths أو تفاصيل SQL.
7. محرك التوصية: hard filtering active+verified (وفرص bid-enabled) وخدمة/تغطية مطابقة عبر pro_services/pro_service_areas وموقع project؛ وزن شفاف وmatch_reasons، اختبار cold-start والبيانات الناقصة، عدم الادعاء بتعلم آلي غير منفذ. التوصيات المؤجلة في ARCHITECTURE_REVIEW_R2.

## 5. بوابة القبول
- [ ] Laravel migrate على قاعدة PostgreSQL اختبار جديدة، ترحيل تجريبي من snapshot قديم، compare pg_constraint/pg_indexes مع Database.
- [ ] owner/register active، provider pending+draft+upload، admin register 422، role ثابت؛ رفض access قبل الاعتماد وبعد التعليق.
- [ ] محاكاة إرسال owner_id مخالف (403/422)، service_id لا ينتمي للفئة (422 وقيد DB)، مديرية غير مطابقة للمحافظة؛ طلب لا يكتب موقعًا خاصًا؛ direct بلا هدف / published بهدف (422).
- [ ] Scope version conflict 409، قبول متزامن لعرضين واحد فقط، توقيع مزدوج idempotent، private PDF، حالات المراحل والتقييم والنزاع.
- [ ] اعتماد/رفض/تعليق/استكمال يتحقق من المدير والهدف، append-only old/new values غير حساسة، فشل السجل يرد القرار.
- [ ] Test JSON serialization data.user/pro_profile/permissions، الواجهات Flutter decode/snake_case/string IDs وvalidation/pagination، smoke tests على الجهازين.
- [ ] نتائج فعلية مع commit وتاريخ وبيئة اختبار؛ مراجعة فريق Database وFrontend ثم PR، لا ادعاء أن كل endpoints تعمل حاليًا.
