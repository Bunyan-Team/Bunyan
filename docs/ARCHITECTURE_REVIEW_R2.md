# سجل قرارات إعادة تحليل قاعدة البيانات — R2 / 2026-12-22

## المعتمد لهذا الإصدار (28 جدولًا)
1. دور واحد لكل حساب: owner/provider/admin؛ المالك داخل users بلا owners، المهني pro_profiles (اسم معتمد) مع pro_services والمناطق وألبومات وصور المعرض. الإدارة إجراء تأسيس/إنشاء محمي لا public register.
2. المالك active عند التسجيل؛ مقدم الخدمة pending_approval ثم draft/pending_review/needs_completion/verified، وتفعيل can_submit_bids بعد اعتماد موثق. التعليق/الرفض يمنع الأفعال الجديدة مع حفظ التاريخ.
3. projects: إضافة description,project_type,address_note؛ الأنواع small,medium,residential_complex,villa,other. title VARCHAR(200)؛ location زوج نصي مطابق؛ owner_id FK users.user_id.
4. service_requests: الاحتفاظ بـowner_id,category_id؛ إضافة title؛ FK مركبان (project_id,owner_id) و(service_id,category_id). إزالة site fields المستقلة (governorate_id,directorate_id,address_note) والموقع عبر المشروع. direct هدف NOT NULL؛ published هدف NULL؛ ترقية السجل نفسه.
5. admin_records: id,admin_user_id,action_type,target_type,target_id,notes,old_values,new_values,created_at؛ users.user_id FK؛ append-only، هدف موجود، manager active، بيانات snapshots منتقاة والقرار والسجل بمعاملة واحدة.
6. Migrations مصدر تنفيذي وSQL مرجع مطابق؛ Backend Laravel modular monolith وFlutter على API V1؛ الحوكمة والتوقيعات والتقييم والمراحل محفوظة. لا جدول إضافي ضمن هذا الإصدار.

## توصيات تنفيذية دون توسيع النطاق
| الأولوية | التوصية | السبب/معيار التحقق |
|---|---|---|
| P0 | تدقيق وترحيل البيانات قبل أي DROP/rename، نسخة احتياطية مع اختبار استعادة | لا فقد لوثائق المالك/ملفات المشروع/مرفقات الرسائل أو اختلاف المواقع القديمة؛ mapping IDs وخطة backfill |
| P0 | فهرس idx_service_requests_matching بعد تغيير الموقع + idx_projects_location_lookup وفهارس FK المهمة وفق EXPLAIN | matching عبر JOIN projects دون تكرار حقول الموقع |
| P0 | منع تغيير موقع مشروع مرتبط بطلب غير ملغى حتى اعتماد سياسة نطاق وموقع؛ freeze سياق العقد الموقع | لا ترشح خدمة بموقع مختلف عن نطاق العرض السابق |
| P0 | lock + unique partial index مقترح offers(service_request_id) WHERE status='accepted' مع UNIQUE(contracts.offer_id) وفحص اتساق المشاركين | تزامن قبول العرض/التوقيع وتوليد المراحل مرة واحدة؛ قرار عقد بديل بعد إنهاء سابق يحتاج حسم |
| P0 | صلاحية جداول audit لحساب تنفيذ منفصل عن مالك DB؛ REVOKE update/delete/truncate + trigger + backups | دفاع متعدد الطبقات؛ ليس ضمانًا ضد superuser |
| P0 | فحص دور مالك المشروع/المهني في Laravel وTriggers؛ لا تغيير دور أو ملكية بلا ترحيل مصرح به | FK وحده لا يفحص دور المستخدم |
| P1 | توحيد email lowercase، تطبيع الهاتف وقرار التفرد وحدود طول الأطوال؛ اختبار التعارض على بيانات قديمة | منع حسابات متكررة وتوافق SQL / Auth / Flutter |
| P1 | احتساب reviews_count وavg_rating وcompleted_projects_count من السجلات الحقيقية مع تحديث متزامن وتحقق count=0 | no reviews ≠ تقييم منخفض؛ الاسم completed_projects_count الحالي يحسب العقود المكتملة بحسب الخطة، لا عدد مشاريع مختلفة؛ تحتاج مراجعة تسمية العرض UI |
| P1 | ضمان تناسق حقل category_id في ملف المهني وخدماته ضمن فئة واحدة إن كان هذا قيد العمل | لا يظهر متخصص بفئة غير مطابقة؛ دعم عدة فئات مستقبلًا يحتاج قرارًا |
| P1 | Schema validation / fixtures لـ quick_specs حسب service_id؛ التحقق من null/نوع البيانات | JSONB ليس بديلًا عن بيانات منظمة قابلة للتحليل |
| P1 | صلاحيات الملفات الخاصة وPolicy لكل سجل؛ idempotency وrate limit، DTO contract tests وOpenAPI 3.1 + Postman بعد الاتفاق | تجربة شبكة ضعيفة، عدم كشف هوية أو وثيقة، توافق حقول JSON |
| P1 | تقييم محرك التوصية على بيانات تمثيلية: precision@k، تغطية، cold-start، حالات عدم وجود مرشحين؛ تسجيل قياسات مجمعة غير حساسة | لا ندعي نجاح علمي قبل اختبار؛ التغطية الفعلية لا مقر العمل |

## اقتراحات تحتاج موافقة جديدة قبل إضافة جدول/حقل
- تصنيف المشروع الحالي يجمع حجمًا (small/medium) ونوعًا (villa/residential_complex). لا نغيّر القائمة المعتمدة الآن؛ فصل project_scale عن building_type مؤجل إذا احتاجت الدراسة مقارنات دقيقة.
- provider_documents / provider_verifications: تعدد الوثائق وانتهاء الترخيص وتاريخ مراجعتها. حاليًا identity_doc_path وcontract_template_path وملاحظات الإدارة؛ نحتاج متطلبات مؤكدة قبل إضافة جداول.
- project_files لمخططات تخص المشروع ككل وليس طلبًا، message_attachments لعدة مرفقات في رسالة، notifications للإشعارات، recommendation_logs لتقييم الترشيح وprovider_lead_states لملاحظات CRM. ليست جزءًا من 28؛ تُدرس عند الحاجة الفعلية بعد موافقة الفريق. لا تُسقط بيانات legacy لهذه الوظائف دون خطة حفظ.
- الفصل بين الحساب الفردي والكيان التجاري/المستخدمين المتعددين؛ دور واحد معتمد في MVP، لا multi-role ولا جدول owners جديد. أي تفويض إنشاء مديرين آخرين أو تغيير دور مستقبلي يحتاج سياسة مستقلة.
- إحداثيات الموقع والمسافة الفعلية لم تُعتمد (المطابقة الحالية بالمحافظة والمديرية). لا نضيف بيانات الموقع الدقيقة دون حاجة وخصوصية واضحة.
- آلية الإنهاء بموافقة الطرفين، إعادة التعاقد بعد الإنهاء، سياسة وصول الحساب المعلق إلى عقد قائم، تعديلات مهني بعد التوثيق وما الذي يعيد المراجعة: تُفصّل مع الفريق قبل تنفيذ مساراتها؛ لا توسع الصلاحيات ضمنيًا.

**مرجع التنفيذ:** [المخطط](./DATABASE_SCHEMA_PLAN.md) و[العقد](./API_CONTRACT_V1.md). هذه وثيقة تصميم لا تقرير اختبار. لا تغير التوصيات عدد الجداول ولا تعدل الكود تلقائيًا.
