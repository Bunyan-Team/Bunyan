# قائمة تحقق الـ `REST APIs` والصلاحيات ولوحة الإدارة (`Laravel`) — المهمة `#1`

هذا الملف المرجعي مخصّص لمطوّر الـ Backend (**`@engmalsayedit-rgb`**) على الفرع **`backend`**.
المواصفات التفصيلية والمنطق الهندسي موضّحة في: [`../docs/BACKEND_LARAVEL_ROADMAP.md`](../docs/BACKEND_LARAVEL_ROADMAP.md) و[`../docs/DATABASE_SCHEMA_PLAN.md`](../docs/DATABASE_SCHEMA_PLAN.md).

---

## الدفعة 1: التأسيس، المصادقة، والثوابت *(ابدأ بها فوراً — 100% مقفلة)*
- [ ] تهيئة مشروع `Laravel 11/12` داخل مجلد `backend/` وربطه بقاعدة بيانات `PostgreSQL` وإعداد `.env.example`.
- [ ] إعداد `Laravel Sanctum` وتقسيم الوحدات وفق `Layered Modular Monolith`.
- [ ] `POST /api/v1/auth/register` — تسجيل حساب جديد + إرجاع Token.
- [ ] `POST /api/v1/auth/login` — دخول بالبريد + التحقق من أن `account_status != suspended`.
- [ ] `POST /api/v1/auth/google` — التحقق من `Google ID Token` وتسجيل الدخول/الإنشاء.
- [ ] `POST /api/v1/auth/forgot-password` — إرسال رابط/رمز استعادة كلمة المرور.
- [ ] `POST /api/v1/auth/logout` & `GET /api/v1/auth/me` — إرجاع بيانات المستخدم + هل لديه `pro_profile` وحالة التوثيق.
- [ ] `GET /api/v1/lookups/locations` — إرجاع المحافظات والمديريات بمعرّفات `Flutter` الثابتة (`amanat_alasimah` بمديرياتها الـ 10 وغيرها).
- [ ] `GET /api/v1/lookups/categories` — إرجاع الفئات الـ 4 (`engineering, contracting, craftsmen, materials`) والخدمات الـ 16 التابعة لها.

## الدفعة 2: الملف المهني، التوثيق، لوحة المدير، ودليل المهنيين *(100% مقفلة)*
- [ ] `GET /api/v1/pro/profile` & `PUT /api/v1/pro/profile` — جلب/تحديث المسودة والخدمات ونطاق التغطية (`covers_entire_governorate` أو مديريات محددة).
- [ ] `POST /api/v1/pro/profile/documents` — رفع الهوية/الترخيص + صيغة العقد `PDF` في القرص الخاص (`Private Disk`).
- [ ] `POST /api/v1/pro/profile/submit-verification` — التحقق من اكتمال الخطوات الـ 7 وتحويل الحالة إلى `pending_review`.
- [ ] `POST /api/v1/pro/portfolio/albums` — إضافة/تعديل ألبومات الأعمال السابقة وربط كل ألبوم بنوع العمل (`service_id`).
- [ ] `GET /api/v1/pros` — فلاتر الدليل المترابطة (`q, governorate_id, directorate_id, category_id, work_type, verified_only, min_rating, with_portfolio`) + مطابقة التغطية حتى لو كان المقر خارج المديرية + محرك التوصية الموزون (`100` نقطة + رصيد بدء `15/30` للموثّق الجديد) وإرجاع `match_reasons`.
- [ ] `GET /api/v1/pros/{id}` — الملف العام الكامل للمهني + الألبومات + التقييمات وردود المهني (مع إخفاء وثائق الهوية ورقم الجوال الشخصي).
- [ ] **لوحة مدير النظام على الويب (`Laravel Filament` / `Blade`):**
  - [ ] طابور مراجعة التوثيق ومعاينة الهوية وصيغة العقد `PDF`.
  - [ ] إجراء `اعتماد ومنح شارة ترخيص موثّق` أو `طلب استكمال بملاحظة إلزامية`.
  - [ ] تعليق الحساب مع السبب والتاريخ، وإعادة التفعيل + تسجيل `admin_audit_logs`.

## الدفعة 3: طلبات الخدمة، الفرص، والمحادثة السياقية *(المحطة 3)*
- [ ] `GET /api/v1/projects` & `POST /api/v1/projects` — إدارة مشاريع المالك (أو الإنشاء التلقائي مع أول طلب).
- [ ] `POST /api/v1/requests` — إنشاء طلب خدمة (`visibility = direct | published`) + رقائق المواصفات والمرفقات الخاصة.
- [ ] `POST /api/v1/requests/{id}/publish` — ترقية الطلب المباشر إلى منشور على نفس الـ `id` مع حفظ العروض والمحادثة.
- [ ] `GET /api/v1/pro/leads` — قائمة الفرص الواردة للمهني (المباشرة والمنشورة المؤهلة فقط).
- [ ] `GET /api/v1/requests/{id}` — عرض الطلب والمرفقات للمالك أو المهني المخوّل فقط (`403` لغيره).
- [ ] `GET / POST /api/v1/requests/{id}/conversations/{proId}/messages` — محادثة `1-to-1` سرية بين الطرفين.
- [ ] `POST /api/v1/requests/{id}/scope-clarifications` — ترويج توضيح للوصف العام، رفع `scope_version`، وتحويل العروض السابقة تلقائياً إلى `needs_reconfirmation`.

## الدفعة 4: العروض، العقود الموحّدة، التنفيذ والاستلام، والتقييم *(المحطتان 4 و5)*
- [ ] `POST /api/v1/requests/{id}/offers` & `PUT /api/v1/offers/{id}` — تقديم أو تأكيد/تحديث عرض السعر (`YER / SAR / USD`, `lump_sum | unit_rate`, والمراحل المقترحة).
- [ ] `GET /api/v1/requests/{id}/offers` — مقارنة العروض للمالك.
- [ ] `POST /api/v1/offers/{id}/accept` — إنشاء العقد المرتبط `1-to-1` (`Idempotent`).
- [ ] `GET /api/v1/contracts/{id}` & `POST /api/v1/contracts/{id}/sign` — مراجعة الملخص + صيغة المهني، التوقيع الإلكتروني باللمس من كل حساب، ثم دمجها وتوليد `PDF` نهائي مختوم بـ `SHA-256` عند اكتمال التوقيعين وتوليد مراحل التنفيذ تلقائياً.
- [ ] `POST /api/v1/stages/{id}/updates` — رفع نسبة التقدم (`0–100%`) والصور المؤرخة؛ وعند `100%` تتحول المرحلة إلى `awaiting_handover`.
- [ ] `POST /api/v1/stages/{id}/handover` — قرار المالك (`accept` ← `accepted` أو `request_correction` بملاحظة ← `correction_requested`).
- [ ] `POST /api/v1/contracts/{id}/change-agreements` & `.../approve` — ملحق تغيير بعد التوقيع لا يسري إلا بموافقة الطرفين.
- [ ] `POST /api/v1/contracts/{id}/close` | `.../terminate` | `.../dispute` — الإغلاق (`+1` لرصيد المهني المنجز)، الإنهاء التوافقي، أو رفع خلاف للإدارة.
- [ ] `POST /api/v1/contracts/{id}/reviews` & `POST /api/v1/reviews/{id}/reply` — تقييم واحد موثّق للعقد المغلق + رد واحد للمهني.

## سياسات الأمان والحماية الإلزامية (`403 Forbidden Policies`)
- [ ] فحص تحميل جميع الملفات الخاصة (الهوية، صيغة العقد، مرفقات الطلبات، العقود الموقعة، صور المراحل) عبر `Policies` تُرجع `403` لأي حساب غير مخوّل.
- [ ] فحص `Idempotency` عند تكرار طلب قبول العرض أو التوقيع بسبب ضعف الاتصال.
