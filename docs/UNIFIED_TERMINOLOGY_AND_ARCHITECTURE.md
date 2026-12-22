# الوثيقة المرجعية الموحّدة للمصطلحات ومنطق العمل وبروتوكول التكامل — بُنيان (BUNYAN)

> [!IMPORTANT]
> **القرار المعماري المعتمد — مراجعة 2026-12-22 (R2):** خريطة قاعدة بيانات بُنيان تتكوّن من **28 جدولًا علائقيًا** موزعة على أربع مجموعات. تعتمد الفروع الثلاثة `database` و`backend` و`frontend` المسميات والقواعد أدناه. تلغي هذه النسخة أي تسمية أو عدد جداول أو سياسة تسجيل متعارضة في النسخ السابقة. **Laravel 13 Migrations هي المصدر التنفيذي الوحيد للمخطط**، وملفات PostgreSQL SQL مرجع مطابق لها، وFlutter يتعامل مع البيانات عبر Laravel API فقط.
>
> **مرجع تفاصيل الأعمدة:** [DATABASE_SCHEMA_PLAN.md](./DATABASE_SCHEMA_PLAN.md) و[API_CONTRACT_V1.md](./API_CONTRACT_V1.md)، بنسخ متطابقة في الفروع. توثق هذه المراجعة توسيع المشاريع وطلب الخدمة الموروث الموقع وسجل الإدارة؛ التنفيذ لم يُحدّث بعد. لا يجوز اعتبار وثيقة قديمة متعارضة مرجعًا حاكمًا.

## 1. نطاق النظام: 28 جدولًا بالضبط

الترتيب أدناه هو الترتيب المرجعي لإنشاء Migrations؛ يجوز إضافة قيود مرجعية مؤجلة بعد إنشاء الجداول التي تعتمد عليها (انظر `request_scope_updates.source_message_id`).

| # | الجدول الرسمي | المجموعة | المفتاح الأساسي |
|---:|---|---|---|
| 1 | `users` | الحسابات والمرجعيات | `user_id` |
| 2 | `governorates` | الحسابات والمرجعيات | `id` (VARCHAR) |
| 3 | `directorates` | الحسابات والمرجعيات | `id` (VARCHAR) |
| 4 | `categories` | الحسابات والمرجعيات | `id` (VARCHAR) |
| 5 | `services` | الحسابات والمرجعيات | `id` |
| 6 | `pro_profiles` | الحسابات والمرجعيات | `id` |
| 7 | `pro_services` | الحسابات والمرجعيات | مفتاح مركب (`pro_profile_id`، `service_id`) |
| 8 | `pro_service_areas` | الحسابات والمرجعيات | `id` |
| 9 | `pro_portfolio_albums` | الحسابات والمرجعيات | `id` |
| 10 | `pro_portfolio_photos` | الحسابات والمرجعيات | `id` |
| 11 | `projects` | المشاريع والمحادثات | `id` |
| 12 | `service_requests` | المشاريع والمحادثات | `id` |
| 13 | `service_request_attachments` | المشاريع والمحادثات | `id` |
| 14 | `request_scope_updates` | المشاريع والمحادثات | `id` |
| 15 | `conversations` | المشاريع والمحادثات | `id` |
| 16 | `messages` | المشاريع والمحادثات | `id` |
| 17 | `offers` | العروض والعقود | `id` |
| 18 | `offer_milestones` | العروض والعقود | `id` |
| 19 | `contracts` | العروض والعقود | `id` |
| 20 | `contract_signatures` | العروض والعقود | `id` |
| 21 | `contract_events` | العروض والعقود | `id` |
| 22 | `contract_stages` | التنفيذ والحوكمة | `id` |
| 23 | `stage_updates` | التنفيذ والحوكمة | `id` |
| 24 | `stage_update_photos` | التنفيذ والحوكمة | `id` |
| 25 | `change_agreements` | التنفيذ والحوكمة | `id` |
| 26 | `reviews` | التنفيذ والحوكمة | `id` |
| 27 | `disputes` | التنفيذ والحوكمة | `id` |
| 28 | `admin_records` | التنفيذ والحوكمة | `id` |

**لا تُضاف جداول `locations` أو `owners` أو `service_providers` أو `construction_projects` أو `service_offers` أو `administrative_records` أو `admin_audit_logs` أو `provider_lead_states` إلى المخطط النهائي تلقائيًا**؛ بعضها جداول قديمة، وبعضها أفكار إضافية تستلزم قرارًا جديدًا إذا أُريد تغيير العدد 28. **المالك** يمثَّل بمستخدم ذي `users.system_role = 'owner'`، وترتبط مشاريعه بـ `projects.owner_id → users.user_id`؛ لا يتطلب المخطط المعتمد جدول `owners` مستقلًا.

## 2. المسميات الموحّدة والتوافق بين الفروع

| الاسم القديم أو المتعارض | الاسم المعتمد |
|---|---|
| `users.id` | `users.user_id` |
| `service_providers` | `pro_profiles` |
| `construction_projects` | `projects` |
| `service_offers` | `offers` |
| `administrative_records` / `admin_audit_logs` | `admin_records` |
| `project_stages` | `contract_stages` |
| `project_files` (لمرفقات الطلب) | `service_request_attachments` |
| `provider_services` | `pro_services` |
| `provider_service_areas` | `pro_service_areas` |
| `provider_portfolio_albums` / `provider_portfolio_photos` | `pro_portfolio_albums` / `pro_portfolio_photos` |
| `locations` كمصدر للمحافظات والمديريات | `governorates` + `directorates` مستقلان |
| `users.role` أو `user`/`moderator`/`guest` | `users.system_role` بقيم `admin`/`owner`/`provider` |
| `pending` / `pending_approval` متضاربتان | **`pending_approval` فقط** |

تُحدّث أسماء الـModels و`$table` و`$primaryKey` و`belongsTo`/`hasMany` و`foreignKey`، والـControllers وForm Requests وResources والاختبارات وعقود API؛ **لا يكفي إعادة تسمية ملفات SQL**. يجب مراجعة جميع الاستعلامات اليدوية، وسياسات التفويض، وبيانات الاختبار والـSeeders.

## 3. إدارة المستخدمين والتسجيل والتوثيق

- `users.user_id` هو المفتاح الأساسي الرقمي؛ جميع العلاقات التي تشير إلى المستخدم تستخدم `users(user_id)`، بما فيها `pro_profiles.user_id` و`projects.owner_id` و`admin_records.admin_user_id`.
- `system_role` قيمة مفردة NOT NULL محصورة بـ `CHECK` في `admin`، `owner`، `provider`. **كل حساب يمتلك دورًا واحدًا فقط؛ لا تبديل للأدوار من واجهة المستخدم ولا Multi-Capability؛ Trigger يمنع تغيير الدور لحساب التطبيق حتى دون ملف مهني.** لا جدول `owners`؛ المالك داخل `users`. حساب المدير يُنشأ بإجراء إداري محمي، والمدير الأول بإجراء تأسيس موثق؛ لا يقبل التسجيل العام `admin`.
- `account_status` محصور بقاعدة `CHECK` في: `active`، `pending_approval`، `suspended`، `rejected`. لا تستخدم القيمة المختصرة `pending`.
- **المالك:** يسجل بدور `owner` ويصبح `active` مباشرة؛ يستطيع إنشاء مشاريع وطلبات خدمة. متطلبات الهوية أو الوثائق اللازمة لتوقيع عقد تُتحقق عند مرحلة التعاقد، دون منع التسجيل أو التصفح.
- **المهني:** يسجل بدور `provider` وحالة `pending_approval`، ويمكنه إنشاء `pro_profiles` واستكمال بياناته ورفع وثائق التحقق أثناء انتظار الموافقة. لا يجوز أن يمنعه Trigger من حفظ الملف وهو قيد المراجعة.
- حالات التحقق المهني `pro_profiles.verification_status`: `draft`، `pending_review`، `needs_completion`، `verified`. لا يظهر المهني في الدليل المعتمد ولا يرسل عروضًا إلا بعد اعتماد الإدارة.
- **عند الاعتماد:** تُحدَّث حالة المستخدم إلى `active`، وحالة الملف إلى `verified`، وتُفعَّل `can_submit_bids = true` (حقل معتمد افتراضيه false)، ويُسجل القرار في `admin_records` داخل Transaction واحدة. إذا لم يوجد العمود في التنفيذ الحالي يُضاف بالترحيل الآمن.
- **عند التعليق أو الرفض:** يُحظر إرسال عروض جديدة مع حفظ السجلات التعاقدية السابقة. يجب التحقق من الصلاحية على الخادم، وليس بالاعتماد على إخفاء الزر في Flutter فقط.
- يُسمح بمصادقة Google عند دعمها مع ضمان وجود طريقة مصادقة صالحة (كلمة مرور مجزأة أو `google_id`) والتحقق من صحة الهاتف والبريد.

### قاعدة الصلاحية قبل إرسال العرض

لا يقبل `POST /api/v1/service-requests/{id}/offers` عرضًا من مهني إلا إذا:
1. `users.system_role = 'provider'`.
2. `users.account_status = 'active'`.
3. `pro_profiles.verification_status = 'verified'`.
4. تتطابق هوية المرسل مع `pro_profiles.user_id`.
5. `pro_profiles.can_submit_bids = true` وتتحقق مطابقة الخدمة والتغطية ووجهة الطلب وحالته ونسخة نطاقه.

## 4. المحافظات والمديريات: علاقة إلزامية متكاملة

**القرار النهائي:** المحافظات والمديريات جدولان مستقلان؛ لا يُسمح باختيار مديرية قبل اختيار محافظة، ولا يجوز ربط مديرية بمحافظة غير المحافظة التابعة لها.

- `governorates(id VARCHAR(50) PRIMARY KEY, name_ar, sort_order)`.
- `directorates(id VARCHAR(50) PRIMARY KEY, governorate_id VARCHAR(50) NOT NULL REFERENCES governorates(id) ON DELETE RESTRICT, name_ar, sort_order)`.
- يضاف `UNIQUE(id, governorate_id)` إلى `directorates` لتمكين المفتاح الأجنبي المركب.
- في `projects` فقط: `governorate_id` إلزامي و`directorate_id` إلزامي، مع `FOREIGN KEY (directorate_id, governorate_id) REFERENCES directorates(id, governorate_id) ON DELETE RESTRICT`. لا يكفي مفتاح أجنبي منفصل للمديرية وحدها، لأنه لا يمنع إرسال زوج غير متطابق.
- `service_requests` يرث الموقع عبر `project_id` ولا يخزن `governorate_id` أو `directorate_id` أو `address_note`؛ يعرض API موقع المشروع ضمن كائن `location` للقراءة فقط.
- في `pro_service_areas`: `governorate_id` إلزامي؛ إذا كانت `covers_entire_governorate = true` يجب أن تكون `directorate_id IS NULL`، وإذا كانت `false` يجب تحديد مديرية صحيحة تابعة للمحافظة نفسها. يُفرض ذلك بقيد `CHECK` وبـFK مركب للمديرية عند وجودها.
- **Flutter:** حقل المديرية معطّل حتى اختيار المحافظة؛ عند تغيير المحافظة تُمسح المديرية المختارة وتُحمّل مديريات المحافظة الجديدة فقط. لا يرسل التطبيق معرّف مديرية من محافظة أخرى.
- **Laravel:** التحقق من `governorate_id` أولًا، ثم `directorate_id` وفق المحافظة المختارة؛ يُعاد خطأ تحقق `422` إذا كانت المديرية غير تابعة للمحافظة، حتى لو تجاوز العميل قيود الواجهة.
- **PostgreSQL:** المفاتيح الأجنبية المركبة هي الضمان النهائي لصحة العلاقة، بما في ذلك عند إدخال البيانات من خارج التطبيق.

المحافظات الست ذات المعرّفات الثابتة: `amanat_alasimah`، `sanaa_gov`، `aden`، `taiz`، `ibb`، `hadhramaut`؛ وتُزرع المديريات الـ27 من قائمة المعرّفات المعتمدة في خطة الـ28 جدولًا. تُستخدم `upsert` في Seeder لتجنب التكرار. لا تُعاد المحافظة والمديرية كنص حر قابل للاختلاف بين المستخدمين.

## 5. العلاقات والقيود المرجعية الحاكمة

- `pro_profiles.user_id → users.user_id` مع `UNIQUE(pro_profiles.user_id)`.
- `projects.owner_id → users.user_id`؛ المستخدم المالك يمكنه إنشاء عدة مشاريع.
- `projects` يضيف `description`, `project_type` (small, medium, residential_complex, villa, other), `address_note`؛ الحالات active/completed/archived.
- `service_requests` يحتفظ بـ`project_id, owner_id, category_id, service_id` ويضيف `title`، ويزيل حقول الموقع المستقلة. `UNIQUE(projects.id,owner_id)` + FK `(project_id, owner_id)`؛ `UNIQUE(services.id,category_id)` + FK `(service_id,category_id)`؛ يُستنتج المالك من المصادقة.
- `service_requests.target_pro_id → pro_profiles.id`؛ direct يتطلب هدفًا وpublished يتطلب NULL. الانتقال direct → published يحافظ على الطلب والعروض ويصفّر الهدف.
- `offers.service_request_id → service_requests.id` و`offers.pro_profile_id → pro_profiles.id`.
- `contracts.offer_id → offers.id` مع `UNIQUE(contracts.offer_id)`؛ لا يقبل الطلب أكثر من عرض معتمد فعّال واحد وفق منطق المعاملة.
- `reviews.contract_id → contracts.id` مع `UNIQUE(reviews.contract_id)`، والتقييم بين 1 و5.
- `conversations(service_request_id, pro_profile_id)` فريد؛ المحادثة مرتبطة بطلب ومهني محددين.
- `contract_signatures(contract_id, signer_role)` فريد؛ تحفظ موافقة كل طرف وتوقيعه.
- `contract_stages.progress_percent` من نوع `SMALLINT` مع `CHECK (progress_percent BETWEEN 0 AND 100)`.
- `pro_service_areas` يطبق `CHECK ((covers_entire_governorate = true AND directorate_id IS NULL) OR (covers_entire_governorate = false AND directorate_id IS NOT NULL))`.
- المبالغ المالية `NUMERIC(14,2)`، والكميات `NUMERIC(12,2)`، والعملة محصورة في `YER` و`SAR` و`USD`، وحقول المواصفات المنظمة تستخدم `JSONB` بالقيم الافتراضية المناسبة (`{}` للكائن و`[]` للقائمة).
- تُفرض قيود `CHECK` صريحة على حالات الطلب والعرض والعقد والمرحلة والنزاع وعلى الأدوار والعملات وفق مخطط الـ28 جدولًا، وتُراجع حالات الانتقال في Laravel.
- تُستخدم `ON DELETE RESTRICT` في العلاقات التي تحفظ السجل التاريخي، ولا يُسمح بالحذف الفيزيائي المتسلسل للعقود والعروض والمراحل والتوقيعات والتقييمات والنزاعات وسجلات التدقيق.

**اعتماديات الإنشاء:** يحتوي `request_scope_updates.source_message_id` على علاقة اختيارية إلى `messages.id`؛ يُنشأ جدول تحديثات النطاق أولًا دون هذا المفتاح، ثم يضاف المفتاح الأجنبي في Migration لاحقة بعد إنشاء `messages`، أو يُعاد ترتيب إنشاء الجداول مع معالجة الاعتماديات. لا تُنشئ FK لجدول غير موجود.

## 6. حوكمة PostgreSQL 18 ومشغلاتها

تُنشأ دوال `PL/pgSQL` وTriggers عبر Laravel Migrations، مع اختبارات تثبت النتائج:
1. منع `UPDATE` و`DELETE` على `admin_records` و`contract_events` و`request_scope_updates` عبر `RAISE EXCEPTION`. ويُراعى أن صلاحيات مالك قاعدة البيانات/المشرف الأعلى ليست ضمانًا ضد العبث الإداري؛ تُضبط صلاحيات قاعدة البيانات والنسخ الاحتياطية والتدقيق كذلك.
2. بعد إدراج تقييم جديد في `reviews`، إعادة حساب `pro_profiles.avg_rating` و`reviews_count`، مع مراعاة التزامن ومنع تضارب التحديثات. إذا سُمحت تعديلات التقييم مستقبلًا فيجب توسيع المشغل ليغطيها.
3. عند زيادة `service_requests.scope_version`، تتحول عروض `offers` ذات الحالة `sent` إلى `needs_reconfirmation`؛ لا يغير المشغل العروض المقبولة أو المغلقة دون قاعدة عمل صريحة.
4. توثيق اعتماد المهني وتعليقه وقرارات الإدارة في `admin_records` مع `id, admin_user_id, action_type, target_type, target_id, notes, old_values, new_values, created_at`. تحقق من المدير النشط والهدف وملاءمة الإجراء؛ البيانات المنتقاة لا تحوي أسرارًا؛ القرار والسجل في معاملة واحدة؛ منع UPDATE/DELETE/TRUNCATE لحساب التطبيق.

### الفهارس المركبة الإلزامية

- `idx_pro_profiles_directory` على `pro_profiles (verification_status, category_id, avg_rating DESC, completed_projects_count DESC)`.
- `idx_pro_service_areas_lookup` على `pro_service_areas (governorate_id, directorate_id, covers_entire_governorate, pro_profile_id)`.
- `idx_service_requests_matching` على `service_requests (visibility, status, category_id, service_id, project_id)`؛ `idx_projects_location_lookup` على `projects (governorate_id, directorate_id, id)` لدعم JOIN.
- `idx_offers_request` على `offers (service_request_id, status)`.
- `idx_contract_stages_order` على `contract_stages (contract_id, sort_order)`.

## 7. عقد API بين Laravel وFlutter

المرجع الموحّد: [API_CONTRACT_V1.md](./API_CONTRACT_V1.md). Prefix `/api/v1`، مفاتيح snake_case، جميع معرفات JSON نصوص، مبالغ عشرية نصوص، توقيت UTC ISO 8601، نجاح `{success,message,data,meta}`، خطأ `{success,message,code,errors}` (errors دائمًا كائن؛ code ثابت uppercase). تُرحّل صيغة error_code القديمة بالتنسيق بين الفريقين، لا غلافان دائمًا. تستخدم الشاشات data.user وpro_profile وpermissions المعادة من الخادم؛ لا يُستعمل role أو provider_id أو profile القديم بدل الحقول المعتمدة.
- الموقع يُرسل عند المشروع أو إعداد منطقة التغطية، لا عند طلب الخدمة؛ موقع الطلب قراءة فقط.
- `owner_id` و`status` وأذونات العرض تأتي من الخادم لا من العميل؛ Policies لكل سجل.
- private storage للملفات الحساسة، ولا تعرض الموارد العامة المسارات الداخلية أو الوثائق.
- المسارات المستهدفة في العقد ليست إثباتًا على تنفيذها؛ التغييرات الكاسرة لها اختبارات مشتركة.

## 8. مصدر الحقيقة التنفيذي وخطة ترحيل الفروع

1. **تصميم معتمد:** هذه الوثيقة + تفاصيل مخطط الـ28 جدولًا بعد مزامنة خطة `docs/DATABASE_SCHEMA_PLAN.md` في `main`. عند تعارض قديم، تتقدم قرارات هذه الوثيقة.
2. **التنفيذ:** Migration مستقل لكل جدول في Laravel 13، مرتب حسب الاعتماديات، وMigration إضافية للـTriggers والقيود المرجعية المؤجلة. Laravel Migrations هي المصدر التنفيذي للمخطط.
3. **المرجع SQL:** ملفات `database/sql/*.sql` تطابق تعريفات Migrations حرفيًا في أسماء الأعمدة وأنواعها والقيود والعلاقات والفهارس، وتستخدم للمراجعة والاختبار والتوثيق؛ لا تُنفَّذ بالتوازي لإنشاء الجداول نفسها فوق Migrations.
4. **التكامل:** تتبع Models/Controllers/Resources/Requests/Policies/Seeders في Backend هذا المخطط؛ وتتبع نماذج Dart وخدمات API في Frontend عقد الاستجابات نفسه.
5. **الترحيل الآمن:** قبل استبدال الجداول القديمة أو إعادة تسميتها تُجرى مراجعة بيانات ونسخة احتياطية وخطة Migration تصاعدية (rename/backfill/constraints)، مع اختبارات على قاعدة منفصلة. **ممنوع `migrate:fresh` أو `DROP ... CASCADE` على قاعدة تحتوي بيانات حقيقية** دون خطة معتمدة.
6. **بوابة الدمج:** مراجعة مشتركة لـBackend وDatabase وFrontend؛ تشغيل `php artisan migrate` و`migrate:status` وSeeders واختبارات التسجيل/التوثيق/المواقع/العروض/العقود؛ توثيق التغييرات الكاسرة قبل الدمج إلى `main`.

## 9. المسؤوليات التنفيذية للفريق

### Backend — `@engmalsayedit-rgb` — فرع `backend`، Issue `#1`

- تعديل Laravel Migrations لتطابق الجداول الـ28 (كل جدول بملف مستقل)؛ إزالة اعتماد أسماء `service_providers` و`construction_projects` و`service_offers` و`administrative_records` و`locations` في التصميم النهائي.
- تحديث Eloquent Models والمفاتيح (`User::$primaryKey = 'user_id'`، و`ProProfile` و`Project` و`Offer` و`AdminRecord`) والعلاقات والـControllers وForm Requests والـResources.
- تطبيق تسجيل المالك الفوري وتسجيل المهني المعلّق مع السماح بإكمال ملفه ومنع العروض حتى التوثيق.
- تنفيذ API المحافظات والمديريات والتحقق من تطابقهما؛ وإضافة اختبارات العلاقات والتوقيعات والحوكمة.

### Database — `@ahmedobeed339-cmyk` — فرع `database`، Issue `#4`

- مراجعة مخطط الـ28 جدولًا وتحديث SQL المرجعي، خاصة استبدال كل `REFERENCES users(id)` بـ`REFERENCES users(user_id)`.
- توحيد `admin_records` بدل `admin_audit_logs`، والأدوار وحالات الحساب، وقيود المحافظات والمديريات والمفاتيح المركبة.
- مراجعة الفهارس و`CHECK` و`UNIQUE` و`ON DELETE RESTRICT` ودوال/Triggers الحوكمة، ومطابقة نتائجها مع Laravel Migrations.
- إعداد تقرير فروقات SQL/Migrations ومراجعة Seeders المحافظات الست والمديريات الـ27 والفئات الأربع والخدمات الـ16.

### Frontend — `@Ali778673009` — فرع `frontend`، Issue `#3`

- تحديث Models وAPI Client وربطها بالحقول والحالات الجديدة، وعدم استخدام `pending` أو مفاتيح المواقع الرقمية القديمة.
- جعل اختيار المديرية غير متاح حتى اختيار المحافظة، وتصفيرها عند تغيير المحافظة، ومعالجة `422` عند عدم تطابقها.
- دعم رحلة المالك الفوري والمهني المنتظر والمرفوض والمعلّق، وإظهار وظائف العروض والعقود والتوقيعات والمراحل والتقييمات والنزاعات عبر API.
- اختبار التدفقات كاملة بالتنسيق مع Backend، والحفاظ على الواجهات الحالية ما لم يتطلب العقد الموحد تعديلها.

---

> **حالة التنفيذ:** هذه وثيقة تصميم R2؛ لا تعني أن Migrations أو SQL أو Flutter أو API قد عُدلت أو اختُبرت بالفعل. يُنفذ كل عضو مهامه على فرعه وفق [خطة التنفيذ](./BACKEND_LARAVEL_ROADMAP.md) وتُراجع PRs قبل الدمج. التوصيات التي تغيّر النطاق موثقة منفصلة في [ARCHITECTURE_REVIEW_R2.md](./ARCHITECTURE_REVIEW_R2.md).
