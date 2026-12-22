# خارطة عمل Backend — Laravel REST APIs / PostgreSQL، إصدار R2 (2026-12-22) — Issue #1

> خطّة تنفيذ جديدة متوافقة مع القرارات المعتمدة وليست نسبة إنجاز. مسؤول Backend: @engmalsayedit-rgb على backend؛ مسؤول SQL @ahmedobeed339-cmyk على database؛ مسؤول Flutter @Ali778673009 على frontend. [المخطط 28 جدولًا](./DATABASE_SCHEMA_PLAN.md) | [المعمارية](./UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md) | [العقد API V1](./API_CONTRACT_V1.md) | [التوصيات](./ARCHITECTURE_REVIEW_R2.md).

## البنية الهندسية
Layered Modular Monolith على Laravel + Sanctum + PostgreSQL؛ Flutter Mobile/Web ولوحة الإدارة لا تتصل بالقاعدة مباشرة، لا Blade/Filament للواجهات. لا Microservices في MVP. لا ننشئ مخططًا مستقلًا خاصًا بالـBackend.
```mermaid
flowchart TD
    F[Flutter Mobile / Web Admin] -->|HTTPS JSON / Bearer| R[Routes + Middleware]
    R --> C[Form Requests + Controllers + Policies]
    C --> S[Domain Services / Transactions]
    S --> M[Eloquent Models / Resources]
    M --> P[(PostgreSQL 28 domain tables)]
    S --> FS[Private file storage]
    S --> REC[Recommendation Engine]
    REC --> M
```

- Modules: Auth, Providers, Directory, Projects, ServiceRequests, Offers, Contracts, Execution, Conversations, Reviews, Administration, Recommendation.
- `routes/api.php` يعلن المسار، FormRequest يتحقق من البيانات، Controller ينسق، Policy يتحقق من الدور والحالة والملكية، Service ينفذ المعاملة، Model يربط المخطط، Resource يسلسل JSON وفق العقد.
- لا SQL مكرر لإنشاء نفس الجداول: Laravel Migrations المصدر التنفيذي الوحيد، SQL فرع database مرجع مطابق. لا إعادة تشغيل SQL فوق Migrations.
- مسؤول Backend ينسق Migrations وModels مع عضو Database؛ لا يُنشئ قاعدة مختلفة ولا يستبدل بيانات قائمة ب`migrate:fresh`. مراجعة `php artisan migrate:status` ونسخة احتياطية مستعادة على قاعدة معزولة أولًا، خطة forward migration، اختبار rollback أو استعادة.
- لا افتراض توافق 100%: فرع backend الحالي يضم Migrations سابقة بـ16 جدول نطاق، واستعمال owners/service_providers/locations/construction_projects/service_offers/administrative_records، ولم تُشغّل اختبارات جديدة في تحديث التوثيق. AUTH_API / API_CONTRACT_CHECKLIST يجب أن يميزا الحالي عن المستهدف.

## الدفعة 0: اتفاق التكامل والترحيل
1. جرد الجداول والحقول والـFK والـEnums في SQL/Migrations، مطابقة بالاسم والنوع والقيد؛ إعداد خطة نقل بيانات للمخطط 28.
2. ترحيل مسميات legacy دون فقد بيانات؛ لا حذف تلقائي للـ owners أو locations، أو وثائق مشروع أصلية أو مرفقات رسائل. تدقيق اختلاف المالك/الفئة/موقع الطلب مع المشروع قبل إضافة قيود FK أو حذف حقول؛ حفظ السجلات التي لا يمكن تعيينها، توثيق تحويل IDs والسجل التاريخي.
3. إنشاء Migrations للـ28 حسب الاعتمادية، مفاتيح مؤجلة للرسائل، دوال وTriggers وSeeders، فهارس R2، اختبار PostgreSQL منفصل. تفعيل Eloquent User.user_id، الروابط والإدخال الآمن؛ roles واحد فقط.
4. مراجعة عقد V1 مع Flutter، إعداد Resources وDTO fixtures، جدول alias مؤقت للتغييرات الكاسرة (error_code القديم، profile، current_page، numeric IDs، lookups/locations). عدم إتاحة route غير مكتمل من الواجهة.

## الدفعة 1: الحسابات والمراجع
- `users, governorates, directorates, categories, services`. User.user_id، دور واحد owner/provider/admin؛ owner active مباشرة، provider pending_approval بقدرات إكمال الملف، لا admin تسجيل عام؛ مدير أول تأسيس موثق.
- تحسين AuthController / UserResource / ApiResponse: role ثابت، profile المهني باسم pro_profile، data.user/permissions، معرّفات نصية، أخطاء code، meta.page. تحقق من الحالة في كل request بعد تسجيل الدخول، لا الاعتماد على UI.
- التسجيل/الدخول/me/logout، Google الآمن، تحديث الحساب واستعادة كلمة المرور؛ مسارات المراجع `/governorates`, `/governorates/{id}/directorates`, `/lookups/categories`, `/lookups/categories/{id}/services`. لا مديرية قبل المحافظة، 422 عند التعارض. 6 محافظات/27 مديرية/4 فئات/16 خدمة من Seeder مطابق.
- **القبول:** owner active/provider pending/admin register رفض؛ owner لا profile مهني ولا تبديل دور، provider يستطيع draft قبل الاعتماد، unauthorized 401/403؛ serialization وأخطاء مطابقة للعقد.

## الدفعة 2: الملف المهني والتوثيق والدليل والإدارة
- `pro_profiles, pro_services, pro_service_areas, pro_portfolio_albums, pro_portfolio_photos, admin_records`؛ admin_records في ترتيب DB النهائي بعد الجداول التي يدققها. لا جداول owners أو service_providers موازية.
- الملف `/pro/profile`، upload private، submit-verification، portfolio، دليل `/pros`. اعزل وثائق الهوية والقالب عن public DTO.
- تحقق من provider active+verified+can_submit_bids, service وcoverage قبل الوصول للطلبات/إرسال العروض. مراجعة الإدارة في Transaction واحدة + سجل immutable R2 (old/new values منتقاة). رفض/تعليق لا حذف للتاريخ. الإكمال يحتاج pending_review/needs_completion وفق الحالات.
- توصية MVP: matching rule-based ثم weighted scoring 100 نقطة من دراسة UI: 30 أعمال مرتبطة، 30 سمعة (cold-start 15/30 للمؤهل الجديد)، 20 دقة الموقع، 20 خبرة/استجابة/اكتمال؛ الأوزان baseline سابق، تحتاج تقييم قبل الادعاء بنتائج علمية. لا تُخترع بيانات زمن الاستجابة، احسبها من سجلات موجودة أو طبّع الأوزان/حدد سياسة missing data بعد مراجعة. تعادل بأقدم verified_at أو منجزات مع معيار معلن. match_reasons للشفافية.
- **القبول:** الملف قبل الاعتماد، hard filter الموقع/الخدمة، لا وصول عام للوثائق؛ قرار الإدارة والسجل متزامنان، audit لا UPDATE/DELETE/TRUNCATE لحساب التطبيق.

## الدفعة 3: المشاريع والطلبات والمحادثات
- `projects`: title/description/project_type/address_note + موقع ومالك؛ نوع small/medium/residential_complex/villa/other؛ حالة active/completed/archived. `service_requests`: title, owner_id, project_id, category_id, service_id, description, quick_specs, visibility, target_pro_id, scope_version, status؛ لا location columns؛ JOIN projects عند البحث. المالك يُستنتج من التوكن، وFK المركب يضبط المالك والفئة.
- `service_request_attachments, request_scope_updates, conversations, messages`؛ طلب direct هدف مؤهل، published هدف NULL؛ ترقية المنشور تحفظ id؛ لا طلب يتيم. لا provider_lead_states أو message_attachments إضافية في MVP؛ اشتقاق الفرص من حالات الطلب والعرض/المحادثة. مرفقات الرسائل وفق عمود attachment_path الحالي.
- API `/projects` و`/projects/{id}/service-requests`، `/service-requests/{id}/publish`، scope-clarifications، cancel، recommendations، `/pro/leads`، conversations/messages. أي تغيير نطاق يرفع version ويبطل العروض sent فقط.
- **القبول:** مالك خاطئ/خدمة من فئة أخرى مرفوضان، لا قبول موقع مستقل، مستهدف direct صحيح، لا محادثة خارج الأطراف، لا تعديل موقع يؤدي لانحراف الطلب دون سياسة.

## الدفعة 4: العروض والعقود والتنفيذ والتقييم
- `offers, offer_milestones, contracts, contract_signatures, contract_events, contract_stages, stage_updates, stage_update_photos, change_agreements, reviews, disputes`.
- قفل الطلب في قبول العرض، تحقق النسخة/حالة العرض/المشارك/المبلغ/العملة/التسعير، قيد عرض مقبول واحد لكل طلب، مع idempotency وتوليد العقد مرة واحدة. عرضان متزامنان لا ينتجان عقدين.
- التوقيع من حساب الطرف نفسه، حقل signer_role مشتق، UNIQUE(contract_id,signer_role)، دمج PDF الخاص بعد اكتمال التوقيعين + SHA-256، توليد المراحل مرة واحدة.
- progress من 0 إلى100، عند 100 في انتظار الاستلام، المالك يوافق أو يطلب تصحيحًا، اتفاق تعديل مستقل بموافقة الطرفين، لا تعديل snapshot العقد الموقع. قبل إنهاء/إغلاق العقد تحقق من الشروط وموافقة الطرفين حيث يلزم.
- إغلاق مكتمل يُحدث الإحصاءات مرة واحدة؛ تقييم واحد لكل عقد مؤهل، متوسط من reviews؛ حفظ سجلات النزاع والقرار؛ لا حذف تاريخ مالي/تعاقدي.
- **القبول:** اختبارات تزامن قبول/توقيع/توليد مراحل، حقوق الوصول، إغلاق، ratings، scope conflicts وHTTP 409.

## تسليم كل دفعة
| المخرج | من يقوم به | معيار القبول |
|---|---|---|
| Migrations / Models / API / Policies / Resources | Backend | migrate وFeature/Unit tests على قاعدة اختبار محددة |
| SQL / ERD / Seeders / constraints / indexes | Database | diff SQL↔Migrations + pg_constraint,pg_indexes وEXPLAIN؛ ERD يظهر موقع الطلب الموروث |
| DTO/Enums/API Client وواجهات المالك والمهني والمدير | Frontend | flutter analyze + flutter test + contract fixtures ومحاكي journey |
| التوثيق | الجميع | نفس نسخة R2 من docs على الفروع، مراجعة PR مشتركة، نتائج اختبار فعلية موثقة |

لا يعتبر إنجاز تصميم UI سابق أو اختبار 16 جدولًا دليل توافق 28 جدولًا. [قائمة التحقق المفصلة في فرع backend](https://github.com/Bunyan-Team/Bunyan/blob/backend/backend/API_CONTRACT_CHECKLIST.md) و[تقرير توحيد API/JSON](https://github.com/Bunyan-Team/Bunyan/blob/backend/backend/API_UNIFICATION_REPORT.md).
