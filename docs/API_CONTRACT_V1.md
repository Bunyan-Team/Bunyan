# عقد API الموحّد بين Flutter وLaravel — BUNYAN API V1 / R2 (2026-12-22)

> **حالة الوثيقة:** عقد تصميم مستهدف للتنفيذ المتوافق، وليس قائمة APIs عاملة. مرجع البيانات [DATABASE_SCHEMA_PLAN.md](./DATABASE_SCHEMA_PLAN.md)، منطق العمل [UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md](./UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md). تُحفظ هذه النسخة نفسها على main/backend/frontend/database. لا يُنشئ Flutter الجداول ولا يتصل مباشرة بـ PostgreSQL.

## 1. قواعد النقل والتسمية
- Base path: `/api/v1`؛ HTTPS خارج الاختبار المحلي، `Accept: application/json`، `Content-Type: application/json` إلا للرفع multipart/form-data. المصادقة `Authorization: Bearer <token>`؛ لا يعرض أي token في السجلات.
- الحقول snake_case. جميع المعرفات في JSON نصوص (حتى BIGINT/SERIAL)، أما في PostgreSQL فتبقى أنواعها الأصلية. الأدوار والحالات قيم إنجليزية ثابتة، واجهة عربية محلية. المبالغ والكميات عشرية **نصية** دقتها 2 (مثل "1500.00")، نسبة وتقييم وعدد integer/number حسب الحقل، booleans حقيقية لا "true". UTC ISO 8601 مثل "2026-12-22T08:00:00Z". null صريح للقيم الاختيارية غير المتاحة.
- عقد النجاح: `success, message, data, meta`. كائن للعنصر / مصفوفة للقائمة / null عند عدم وجود بيانات. الرسالة عربية قابلة للترجمة، لا يعتمد التطبيق على نصها. meta null لعنصر واحد؛ للقائمة المرقّمة: page, per_page, total, last_page. أعداد pagination أعداد JSON؛ الافتراضي 20 والحد 100 كتوصية تشغيلية. لا حقول مخصصة غير موثقة.
- عقد الخطأ: `success:false, message, code, errors`. code رمز UPPER_SNAKE_CASE ثابت؛ errors كائن يربط اسم الحقل بمصفوفة الرسائل أو {}. الخطة السابقة كانت error_code lowercase؛ التغيير يحتاج تنسيق الإصدار وعدم كسر عميل موجود (محوّل مؤقت على العميل/مسار توافق موثق). لا يدوم غلافان متضاربان. لا تفاصيل exception أو SQL في الردود.
- على اختيار أسماء المسارات: نحتفظ بـ `/auth/me` لأنه موجود في backend؛ اختيار `/me` في المسودة السابقة ليس مسارًا ثانيًا إلزاميًا، يمكن توفير alias مؤقت لنفس الغلاف أثناء الترحيل. الملف المهني `/pro/profile` (مسار سابق موثق)، لا `/pro-profile` موازٍ. طلب الخدمة `/service-requests` لا `/requests`. المراجع القديمة لا تعني وجود alias عامل. 
- Laravel يستنتج المالك ومقدم العرض والمرسل والمدير من الـ token وسياق المورد؛ لا يثق بـ owner_id, pro_profile_id (كهوية المرسل), admin_user_id, account_status, verification_status, can_submit_bids أو status المرسل من العميل. يُرفض حقن الحقول المحمية (422/403 بحسب السبب). الحقول المحسوبة/القراءة فقط لا تُكرر في write DTO.

```json
{
  "success": true,
  "message": "تمت العملية بنجاح",
  "data": {},
  "meta": null
}
```
```json
{
  "success": false,
  "message": "راجع البيانات المدخلة",
  "code": "VALIDATION_ERROR",
  "errors": {"directorate_id": ["المديرية لا تتبع المحافظة المختارة"]}
}
```
```json
{
  "success": true,
  "message": "تم جلب القائمة",
  "data": [],
  "meta": {"page": 1, "per_page": 20, "total": 0, "last_page": 1}
}
```

## 2. HTTP وحالات الخطأ
| HTTP | code (عند الخطأ) | سلوك الواجهة |
|---:|---|---|
| 200 | — | قراءة، تعديل، إجراء ناجح، خروج |
| 201 | — | إنشاء مورد جديد؛ تعيد data المعرف |
| 400 | BAD_REQUEST | طلب غير قابل للقراءة |
| 401 | UNAUTHENTICATED / INVALID_CREDENTIALS | إعادة المصادقة عند فقد الجلسة، عرض خطأ بيانات الدخول |
| 403 | FORBIDDEN / ACCOUNT_SUSPENDED / ACCOUNT_REJECTED / PROVIDER_NOT_VERIFIED | إظهار المنع/حالة الحساب؛ لا تجاوز من الواجهة |
| 404 | NOT_FOUND | غير موجود أو إخفاء وجود مورد خاص عن الغريب |
| 409 | CONFLICT / SCOPE_VERSION_CONFLICT / OFFER_ALREADY_ACCEPTED / INVALID_TRANSITION | تحديث الحالة من الخادم وعدم إعادة قرار قديم |
| 422 | VALIDATION_ERROR | أخطاء الحقول (مصفوفات رسائل) |
| 429 | TOO_MANY_ATTEMPTS | احترام Retry-After إن أُرسل |
| 500 | SERVER_ERROR | رسالة عامة؛ trace داخلي |
| 503 | SERVICE_UNAVAILABLE | إعادة المحاولة المأمونة فقط |

## 3. قاموس البيانات والـ Models
| PostgreSQL | Eloquent Model (PK) | Dart DTO / Model | JSON Resource |
|---|---|---|---|
| users | User (user_id) | UserModel | user |
| governorates | Governorate (id) | GovernorateModel | governorate |
| directorates | Directorate (id) | DirectorateModel | directorate |
| categories | Category (id) | CategoryModel | category |
| services | Service (id) | ServiceModel | service |
| pro_profiles | ProProfile (id) | ProProfileModel | pro_profile |
| pro_services | pivot (pro_profile_id, service_id) | service_ids: List<String> | services |
| pro_service_areas | ProServiceArea | ProServiceAreaModel | service_areas |
| pro_portfolio_albums / pro_portfolio_photos | ProPortfolioAlbum / ProPortfolioPhoto | PortfolioAlbumModel / PortfolioPhotoModel | albums / photos |
| projects | Project | ProjectModel | project |
| service_requests | ServiceRequest | ServiceRequestModel | service_request |
| service_request_attachments | ServiceRequestAttachment | AttachmentModel | attachments |
| request_scope_updates | RequestScopeUpdate | ScopeUpdateModel | scope_updates |
| conversations / messages | Conversation / Message | ConversationModel / MessageModel | conversations / messages |
| offers / offer_milestones | Offer / OfferMilestone | OfferModel / OfferMilestoneModel | offers / milestones |
| contracts / contract_signatures / contract_events | Contract / ContractSignature / ContractEvent | ContractModel / SignatureModel / ContractEventModel | contract / signatures / events |
| contract_stages / stage_updates / stage_update_photos | ContractStage / StageUpdate / StageUpdatePhoto | ContractStageModel / StageUpdateModel / StagePhotoModel | stages / updates / photos |
| change_agreements | ChangeAgreement | ChangeAgreementModel | change_agreements |
| reviews / disputes / admin_records | Review / Dispute / AdminRecord | ReviewModel / DisputeModel / AdminRecordModel | reviews / disputes / admin_records |

PK بقية الجداول `id` إلا pivot؛ Eloquent User يضبط primaryKey=user_id وauth password field=password_hash. العلاقات إلى مستخدم تستخدم users.user_id. لا تعيد الموارد password_hash, google_id, identity_doc_path, contract_template_path أو مفاتيح التخزين الخاصة للعامة. Public Pro DTO ليس User DTO.

## 4. الحالات والثوابت المطابقة لـ CHECK
| الحقل | القيم |
|---|---|
| system_role | owner, provider, admin (دور واحد لكل حساب؛ admin ليس خيار تسجيل عام) |
| account_status | active, pending_approval, suspended, rejected |
| verification_status | draft, pending_review, needs_completion, verified |
| project_type | small, medium, residential_complex, villa, other |
| projects.status | active, completed, archived |
| visibility | direct, published |
| service_requests.status | open, in_offers, contracted, closed, cancelled |
| offers.status | draft, sent, needs_reconfirmation, accepted, rejected, withdrawn |
| pricing_type | lump_sum, unit_rate |
| currency | YER, SAR, USD |
| duration_unit | days, weeks, months |
| contracts.status | pending_both_signatures, awaiting_owner_signature, awaiting_pro_signature, active, completed, mutually_terminated, disputed |
| signer_role | owner, pro (دور توقيع مشتق، لا system_role إضافي) |
| contract_stages.status | pending, in_progress, awaiting_handover, correction_requested, accepted |
| stage_updates.update_type | progress, handover_accept, correction_request |
| change_agreements.status | pending_counterparty, approved, rejected |
| disputes.status | open, under_review, resolved |
| categories.id | engineering, contracting, craftsmen, materials |

governorate_id وdirectorate_id معرفات نصية ثابتة حسب Seeder الرسمي (6 محافظات/27 مديرية)، وservice_id من 16 خدمة مرجعية. لا يُستخدم work_type أو category_code أو location_id بدل الحقول المعتمدة. عند طلب قيمة غير معروفة يعاد 422؛ عند تلقي عميل قديم حالة غير معروفة لا يتيح إجراءات خطرة ويحدّث DTO.

## 5. المسارات المبدئية المستهدفة (بدون البادئة /api/v1)
> كل صف وصف للعقد المستهدف؛ يتعين موافقة Backend وFrontend على DTO لهذا المسار واجتياز الاختبارات قبل اعتباره جاهزًا. الإجراء المحمي يشترط ملكية/مشاركة المورد + حالة الحساب، لا مجرد وجود الدور. الجدول يغطي التدفق الأساسي، ولا يضيف أي جدول خارج الـ28.

### 5.1 المصادقة والمراجع
| Method + path | الصلاحية | جسم الطلب / Query | نجاح data |
|---|---|---|---|
| GET /health | عام | — | app, db_connected (503 عند فشل الخدمة) |
| POST /auth/register | عام | full_name,email,phone,password,system_role,terms_accepted | 201: token,token_type,expires_at,user |
| POST /auth/login | عام | email,password | 200: token,token_type,expires_at,user |
| POST /auth/google | عام | id_token؛ التسجيل الجديد role,phone,terms_accepted,full_name عند الإكمال | 200/201: جلسة أو completion_required (لا token عمل قبل اكتمال الحساب) |
| GET /auth/me | مصادق | — | 200: user |
| POST /auth/logout | مصادق | — | 200: null؛ إلغاء الرمز الحالي |
| POST /auth/forgot-password | عام | email | 200: null؛ رسالة عامة لا تكشف وجود الحساب |
| POST /auth/reset-password | عام | email,token,password,password_confirmation | 200: null |
| PATCH /auth/profile | صاحب الحساب | full_name,phone (حسب سياسة التحقق) | 200: user؛ لا يسمح بتعديل الدور/الحالة |
| GET /governorates | عام | — | قائمة id,name_ar,sort_order |
| GET /governorates/{governorate_id}/directorates | عام | — | قائمة id,governorate_id,name_ar,sort_order |
| GET /lookups/categories | عام | — | قائمة id,title_ar,image_key,sort_order |
| GET /lookups/categories/{category_id}/services | عام | — | قائمة id,category_id,title_ar,is_active |

المالك active مباشرة، المهني pending_approval (دخول محدود لإنشاء/تعديل الملف وقراءة حالته والخروج؛ لا عروض)، المدير ينشأ بإجراء إداري مقيد. suspended/rejected لا يحصلان على جلسة أعمال؛ يفحص الخادم الحالة في الطلبات اللاحقة ويعيد 403/401 حسب صلاحية الرمز. بعد الاعتماد يُحدّث Flutter me ثم ينشئ جلسة صالحة للأعمال إن كانت abilities القديمة محدودة. التسجيل يحصر role في owner/provider؛ لا role افتراضي مخفي إذا لم يختَر المستخدم. تحقق Google ID Token على الخادم قبل إنشاء/ربط حساب، لا تثق باسم/Google ID من الجهاز ولا تربط حسابًا دون إثبات ملكية آمن. الهاتف JSON string؛ اقتراح توافق: تطبيع +967 إلى أرقام دولية مخزنة بلا + (يتوافق مع CHECK الرقمي)، وإدارة التحقق/التفرد بتنسيق الفريق. لا تُخترع موافقة على الشروط عند الترحيل. status_reason يُعرض فقط لصاحب الحساب أو المدير المخوّل، ويجوز ضمن errors.status_reason كمصفوفة رسالة منتقاة عند حساب موقوف/مرفوض؛ لا أسرار.

### 5.2 الملف المهني والدليل
| Method + path | الصلاحية | جسم الطلب / Query | نجاح |
|---|---|---|---|
| GET /pro/profile | provider (pending/active) | — | 200: pro_profile أو null قبل الإنشاء |
| PUT /pro/profile | provider (pending/active) | business_name,category_id,business_phone,headquarters_text,founded_year,years_experience,bio,service_ids,service_areas | 200: pro_profile؛ لا تعدّل verification_status |
| POST /pro/profile/documents | مقدم الملف | multipart identity_document / contract_template (بحسب الحقول المعتمدة) | 200: flags فقط، لا مسار التخزين |
| POST /pro/profile/submit-verification | مقدم الملف | — | 200: pro_profile بحالة pending_review |
| POST /pro/portfolio/albums | مقدم الملف | title,location_label,service_id,summary | 201: album |
| POST /pro/portfolio/albums/{id}/photos | مقدم الألبوم | multipart file,sort_order | 201: photo |
| GET /pros | عام | q,governorate_id,directorate_id,category_id,service_id,min_rating,with_portfolio,page,per_page | قائمة pro public موثق ونشط |
| GET /pros/{id} | عام | — | public pro,albums,reviews,services,service_areas |

النطاق الجغرافي: service_areas صفوف governorate_id,covers_entire_governorate,directorate_id (null عند كامل المحافظة)، لا يخلط موقع المقر والتغطية. الملف غير المعتمد غير ظاهر في الدليل، حتى لو كُتب avg_rating. can_submit_bids إذن إضافي ثابت false عند الإنشاء، وليس مدخلًا من Flutter. صلاحية إرسال عرض مشتقة من role+active+verified+can_submit_bids وشروط الطلب. تبقى وثائق النسخة الحالية حقلي تخزين؛ تعدد وثائق التوثيق توصية لاحقة.

### 5.3 المشاريع والطلبات والمحادثة
| Method + path | الصلاحية | جسم الطلب / Query | نجاح |
|---|---|---|---|
| GET /projects | owner | status,page,per_page | قائمة مشاريعه فقط |
| POST /projects | owner active | title,description,project_type,governorate_id,directorate_id,address_note | 201: project |
| GET /projects/{id} | المالك؛ طرف عقد مخول لحدود العقد فقط | — | project مختصر بحسب Policy |
| PATCH /projects/{id} | مالك المشروع | الحقول القابلة للتعديل فقط؛ لا owner_id/status | 200: project |
| POST /projects/{id}/complete | مالك المشروع | — | 200: project؛ 409 عند التزامات مفتوحة |
| POST /projects/{id}/archive | مالك المشروع | — | 200: project |
| GET /projects/{id}/service-requests | مالك المشروع | status,page,per_page | قائمة طلباته |
| POST /projects/{id}/service-requests | مالك المشروع | title,category_id,service_id,description,quick_specs,visibility,target_pro_id | 201: service_request |
| GET /service-requests/{id} | المالك أو المهني المخوّل | — | service_request حسب Policy |
| POST /service-requests/{id}/attachments | المالك قبل التعاقد | multipart file | 201: attachment |
| POST /service-requests/{id}/publish | المالك قبل التعاقد | — | نفس id، published، target_pro_id=null |
| POST /service-requests/{id}/scope-clarifications | المالك قبل التعاقد | added_note,source_message_id اختياري، expected_scope_version | 200: service_request؛ العروض sent → needs_reconfirmation |
| POST /service-requests/{id}/cancel | المالك قبل التعاقد | reason | 200: service_request أو 409 |
| GET /service-requests/{id}/recommendations | المالك | page,per_page | قائمة pro_profile_id,score,match_reasons |
| GET /pro/leads | provider مؤهل | status,visibility,page,per_page | طلبات مباشرة موجهة إليه أو منشورة مطابقة |
| POST /service-requests/{id}/conversations | المالك/المهني المخوّل | pro_profile_id (اختيار الطرف المقابل للمالك فقط) | 201 أو 200: conversation (نفس الزوج) |
| GET /conversations/{id}/messages | طرف المحادثة فقط | page,per_page | قائمة messages |
| POST /conversations/{id}/messages | طرف المحادثة | body أو multipart attachment | 201: message (sender_user_id من التوكن) |

لا جدول provider_lead_states أو ملاحظات CRM مستقلة الآن؛ قائمة الفرص مشتقة من الطلبات والمحادثات والعروض، وأي توسيع يحتاج مراجعة. موقع الطلب ضمن استجابة read-only location {governorate_id,directorate_id,address_note} من المشروع. لا يقبل API إدخال موقع مستقل، owner_id أو status عند الإنشاء. الفئة المرسلة يجب أن تطابق الخدمة، والمهني الموجه يجب أن يكون مؤهلًا. عند توليد مشروع من شاشة طلب يُنشأ مشروع مكتمل الحقول أولًا أو بمعاملة موثقة ثم الطلب، لا طلب يتيم.

### 5.4 العروض والعقود والتنفيذ
| Method + path | الصلاحية | جسم الطلب / Query | نجاح |
|---|---|---|---|
| POST /service-requests/{id}/offers | provider active+verified+can_submit_bids | scope_version_at_submit,scope_text,exclusions_text,currency,pricing_type,unit_name,quantity,unit_price,total_amount,duration_value,duration_unit,milestones | 201: offer؛ مبلغ unit_rate محسوب/متحقق بالخادم |
| GET /service-requests/{id}/offers | المالك؛ المهني يرى عرضه فقط | page,per_page | قائمة offers |
| PUT /offers/{id} | صاحب العرض قبل القبول | حقول العرض + scope_version_at_submit | 200: offer |
| POST /offers/{id}/reconfirm | صاحب العرض | scope_version_at_submit | 200: offer sent |
| POST /offers/{id}/withdraw | صاحب العرض غير المقبول | — | 200: offer |
| POST /offers/{id}/accept | مالك الطلب | expected_scope_version | 201 عقد، أو 200 لنفس القرار المكرر |
| GET /contracts/{id} | طرف العقد، مدير عند تفويض التدقيق | — | contract وsignatures/stages |
| POST /contracts/{id}/sign | الطرف غير الموقّع | agreed_terms=true + signature file + document version/hash | 200: contract؛ الخادم يستنتج signer_role |
| GET /contracts/{id}/document | الطرف/مدير مخوّل | — | ملف PDF خاص أو رابط مؤقت مخول (ليس JSON stream) |
| GET /contracts/{id}/stages | الطرفان | — | قائمة stages |
| POST /stages/{id}/updates | المهني صاحب العقد | progress_percent_snapshot 0..100,notes,photos[] multipart عند الرفع | 201: update؛ عند 100 awaiting_handover |
| POST /stages/{id}/handover | مالك العقد | decision=accept/request_correction,notes عند التصحيح | 200: stage |
| POST /contracts/{id}/change-agreements | طرف العقد | reason,scope_delta_text,price_delta,duration_delta_days | 201: change_agreement |
| POST /change-agreements/{id}/respond | الطرف الآخر | decision=approve/reject | 200: change_agreement (اعتماد الطرفين) |
| POST /contracts/{id}/close | المالك وفق السياسة بعد الاستلام | — | 200: contract completed |
| POST /contracts/{id}/terminate | الطرفان وفق آلية موافقة موثقة | reason + إثبات موافقة الطرفين على الخادم، لا boolean من طرف واحد | 200: contract mutually_terminated؛ آلية التوقيع التفصيلية تحتاج review |
| POST /contracts/{id}/disputes | طرف العقد | reason | 201: dispute؛ العقد disputed |
| POST /contracts/{id}/reviews | صاحب العقد بعد الإغلاق المؤهل | rating 1..5,comment | 201: review وحساب التقييم |
| POST /reviews/{id}/reply | مهني العقد | pro_reply | 200: review |

كل المبالغ JSON strings، quantity وunit_price لازمان للمعدل الوحدوي؛ لا يحسب العميل total_amount بوصفه حقيقة. التوقيع المزدوج من الحسابين، الملف النهائي الخاص وبصمته SHA-256، توليد المراحل مرة واحدة. عند التكرار يُعاد نفس العقد/النتيجة أو 409 عند اختلاف الطلب. مفتاح قبول فريد + قفل الطلب في Transaction؛ لا يقبل عرضان للطلب أو عرض بنطاق قديم. لا تسوية مالية أو مدفوعات إلكترونية ضمن MVP. إذا لم تُعرَّف بعد آلية إنهاء مزدوج فلا تتيح الواجهة الزر بوصفه عملية جاهزة.

### 5.5 الإدارة
| Method + path | الصلاحية | جسم الطلب / Query | نجاح |
|---|---|---|---|
| GET /admin/verifications | admin active | verification_status,page,per_page | طابور الملفات |
| POST /admin/providers/{id}/approve | admin active | notes | 200: pro_profile + account_status |
| POST /admin/providers/{id}/reject | admin active | notes | 200: القرار |
| POST /admin/providers/{id}/request-completion | admin active | notes | 200: needs_completion |
| GET /admin/users | admin active | system_role,account_status,page,per_page | user list |
| POST /admin/users/{id}/suspend | admin active | notes | 200: user |
| POST /admin/users/{id}/reactivate | admin active | notes | 200: user؛ تحقق المهني قبل إعادة إذن العرض |
| POST /admin/users | admin active + صلاحية إدارة المديرين المقيدة | full_name,email,phone وآلية تأسيس آمنة | 201: admin (لا تسجيل عام ولا رفع ذاتي للصلاحية) |
| GET /admin/disputes | admin active | status,page,per_page | disputes |
| POST /admin/disputes/{id}/resolve | admin active | notes,قرار حل موثق وفق السياسة | 200: dispute |
| GET /admin/audit-logs | admin active مخول | action_type,target_type,target_id,page,per_page | admin_records منتقاة |

إنشاء المدير الأول إجراء تأسيس خارج التسجيل العام؛ قصر إنشاء المديرين على إجراء مفوض ومدقق (لا زر عام لجميع الحسابات الإدارية قبل تحديد سياسة التفويض). لا API لتعديل/حذف admin_records. كل إجراء إداري يكتب السجل داخل نفس Transaction؛ reject → account rejected، request-completion → pending_approval + needs_completion، approve → active+verified+can_submit_bids؛ لا يفتح التعليق القديم العروض تلقائيًا بلا تحقق.

## 6. DTO أمثلة تنفيذية كاملة
### Auth: إنشاء حساب مالك (201) أو تسجيل الدخول (200)
```json
{
  "full_name": "أحمد محمد",
  "email": "owner@example.test",
  "phone": "967771234567",
  "password": "ExampleOnly123!",
  "system_role": "owner",
  "terms_accepted": true
}
```
```json
{
  "success": true,
  "message": "تم إنشاء الحساب",
  "data": {
    "token": "example-token-not-valid",
    "token_type": "Bearer",
    "expires_at": "2027-01-21T08:00:00Z",
    "user": {
      "user_id": "1",
      "full_name": "أحمد محمد",
      "email": "owner@example.test",
      "phone": "967771234567",
      "system_role": "owner",
      "account_status": "active",
      "status_reason": null,
      "has_password": true,
      "email_verified_at": null,
      "terms_accepted_at": "2026-12-22T08:00:00Z",
      "created_at": "2026-12-22T08:00:00Z",
      "pro_profile": null,
      "permissions": {
        "can_create_projects": true,
        "can_edit_profile": false,
        "can_submit_bids": false
      }
    }
  },
  "meta": null
}
```
GET /auth/me يعيد data.user بالبنية نفسها من دون token. provider pending يُرجع can_create_projects=false,can_edit_profile=true,can_submit_bids=false، وpro_profile=null قبل الإنشاء أو {id,business_name,category_id,verification_status,can_submit_bids,avg_rating,reviews_count,completed_projects_count} بعدها. ليس للمهني تغيير الدور من usage_selection بعد التسجيل. permissions ملخص UI محسوب لا بديل عن Policy، وcan_edit_profile هنا الملف المهني (تعديل الحساب العام مستقل).

### Project (POST /projects)
```json
{
  "title": "بناء فيلا سكنية",
  "description": "فيلا من طابقين",
  "project_type": "villa",
  "governorate_id": "amanat_alasimah",
  "directorate_id": "thawrah",
  "address_note": "بالقرب من الحصبة"
}
```
```json
{
  "success": true,
  "message": "تم إنشاء المشروع",
  "data": {
    "id": "10",
    "owner_id": "1",
    "title": "بناء فيلا سكنية",
    "description": "فيلا من طابقين",
    "project_type": "villa",
    "governorate_id": "amanat_alasimah",
    "directorate_id": "thawrah",
    "address_note": "بالقرب من الحصبة",
    "status": "active",
    "created_at": "2026-12-22T08:00:00Z",
    "updated_at": "2026-12-22T08:00:00Z"
  },
  "meta": null
}
```

### ServiceRequest (POST /projects/10/service-requests)
```json
{
  "title": "تصميم مخططات الفيلا",
  "category_id": "engineering",
  "service_id": "1",
  "description": "تصميم المخططات المعمارية والإنشائية",
  "quick_specs": {"floors": 2},
  "visibility": "published",
  "target_pro_id": null
}
```
```json
{
  "success": true,
  "message": "تم إنشاء الطلب",
  "data": {
    "id": "42",
    "project_id": "10",
    "owner_id": "1",
    "category_id": "engineering",
    "service_id": "1",
    "title": "تصميم مخططات الفيلا",
    "description": "تصميم المخططات المعمارية والإنشائية",
    "quick_specs": {"floors": 2},
    "visibility": "published",
    "target_pro_id": null,
    "scope_version": 1,
    "status": "open",
    "location": {
      "governorate_id": "amanat_alasimah",
      "directorate_id": "thawrah",
      "address_note": "بالقرب من الحصبة"
    },
    "created_at": "2026-12-22T08:10:00Z",
    "updated_at": "2026-12-22T08:10:00Z"
  },
  "meta": null
}
```
direct يتطلب target_pro_id="8" والمهني مؤهل، published يتطلب null. لا يعرض موقعًا تفصيليًا خاصًا أو ملفات الطلب لطرف غير مخول. الخدمة "1" مثال معرف مرجعي؛ يختار العميل المعرف من lookup، ولا يفترض ترتيب Seeder.

### Offer (POST /service-requests/42/offers)
```json
{
  "scope_version_at_submit": 1,
  "scope_text": "تصميم مخططات الفيلا",
  "exclusions_text": "الإشراف غير مشمول",
  "currency": "YER",
  "pricing_type": "lump_sum",
  "unit_name": null,
  "quantity": null,
  "unit_price": null,
  "total_amount": "150000.00",
  "duration_value": 10,
  "duration_unit": "days",
  "milestones": [{"sort_order": 1, "title": "تسليم المخططات", "deliverable_summary": "المخططات المطلوبة", "estimated_days": 10}]
}
```
```json
{
  "success": true,
  "message": "تم إرسال العرض",
  "data": {"id": "71", "service_request_id": "42", "pro_profile_id": "8", "scope_version_at_submit": 1, "scope_text": "تصميم مخططات الفيلا", "exclusions_text": "الإشراف غير مشمول", "currency": "YER", "pricing_type": "lump_sum", "unit_name": null, "quantity": null, "unit_price": null, "total_amount": "150000.00", "duration_value": 10, "duration_unit": "days", "status": "sent", "milestones": [{"id": "1", "sort_order": 1, "title": "تسليم المخططات", "deliverable_summary": "المخططات المطلوبة", "estimated_days": 10}], "created_at": "2026-12-22T08:20:00Z", "updated_at": "2026-12-22T08:20:00Z"},
  "meta": null
}
```
### Scope conflict (409)
```json
{
  "success": false,
  "message": "تم تحديث نطاق الطلب. أعد تأكيد عرضك.",
  "code": "SCOPE_VERSION_CONFLICT",
  "errors": {}
}
```

### AdminRecord (GET /admin/audit-logs)
```json
{
  "success": true,
  "message": "تم جلب سجل الإدارة",
  "data": [
    {
      "id": "15",
      "admin_user_id": "4",
      "action_type": "provider_approval",
      "target_type": "pro_profile",
      "target_id": "8",
      "notes": "تمت مراجعة الوثائق واعتماد المهني",
      "old_values": {"account_status": "pending_approval", "verification_status": "pending_review", "can_submit_bids": false},
      "new_values": {"account_status": "active", "verification_status": "verified", "can_submit_bids": true},
      "created_at": "2026-12-22T08:15:00Z"
    }
  ],
  "meta": {"page": 1, "per_page": 20, "total": 1, "last_page": 1}
}
```

## 7. الأمن وحقوق الوصول والاختبار
- Validator + Policy + Service transaction + DB constraints؛ الخادم وحده يحكم الملكية والحالة. GET لمورد خاص يمكن إرجاع 404 لإخفاء وجوده؛ 403 لرفض إذن معروف. الأطراف فقط للمحادثة، والمدير يدقق وفق صلاحية وحالة خلاف مسجلة لا وصول مطلق.
- المرفقات تُرفع multipart مع تحقق النوع والحجم والتخزين الخاص؛ Resource يقدم id/metadata وليس private path. تنزيل وفق Policy (ملف binary أو رابط قصير العمر). لا تسجّل أسرار أو بيانات هوية في audit.
- اختبارات مشتركة: owner active/provider pending/admin ممنوع من register؛ role ثابت؛ ملف مهني قبل الاعتماد وإرسال عرض ممنوع؛ ظهور المهني بعد الاعتماد؛ رفض suspended/rejected وحساب غير المالك؛ مطابقة المحافظة/المديرية والفئة/الخدمة والمالك؛ direct/published؛ موقع الطلب موروث؛ تعارض نسخ النطاق؛ قبول متزامن؛ توقيع متزامن؛ تقييم واحد؛ append-only audit؛ serialization strings/null/date/error code؛ pagination؛ فرص ومحادثات سرية.
- يُنصح بإعداد OpenAPI 3.1 وfixtures JSON مشتركة/contract tests ومجموعة Postman بعد مراجعة الـDTO التفصيلية لبقية المراحل؛ هذه الوثيقة هي baseline نصي ولا تدعي وجود OpenAPI أو endpoints أخرى منفذة.
- أي تعديل في اسم حقل أو حالة أو path كاسر يتطلب تحديد إصدار/فترة توافق وتحديث الوثيقة وMigrations/Resources/Dart DTO/tests في PRs متزامنة قبل الدمج. 
