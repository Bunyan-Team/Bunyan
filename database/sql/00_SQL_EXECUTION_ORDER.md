# ترتيب SQL المرجعي — R2 / 28 جدولًا (Issue #4)

**المصدر التنفيذي:** Laravel Migrations (ملف مستقل لكل جدول مع migrations إضافية للقيود المؤجلة والمشغلات). ملفات SQL هنا مطابقة للمراجعة أو قاعدة اختبار مستقلة؛ لا تُشغل لإنشاء الجداول فوق Migrations. [الخطة الشاملة](../../docs/DATABASE_SCHEMA_PLAN.md).

| # | الملف المتوقع | الاعتماد/ملاحظة |
|---:|---|---|
| 01 | users.sql | user_id؛ self approved_by؛ دور واحد |
| 02 | governorates.sql | نصي |
| 03 | directorates.sql | governorates + UNIQUE(id,governorate_id) |
| 04 | categories.sql | نصي |
| 05 | services.sql | categories, UNIQUE(id,category_id) |
| 06 | pro_profiles.sql | users.user_id UNIQUE, categories |
| 07 | pro_services.sql | profiles, services؛ PK مركب |
| 08 | pro_service_areas.sql | profiles, governorates, directorates؛ FK مركب |
| 09 | pro_portfolio_albums.sql | profiles, services اختياري |
| 10 | pro_portfolio_photos.sql | albums |
| 11 | projects.sql | users, location pair؛ project_type, description, address_note؛ UNIQUE(id,owner_id) |
| 12 | service_requests.sql | projects/users/services/categories/profiles؛ FK المالك والفئة؛ location موروث |
| 13 | service_request_attachments.sql | requests |
| 14 | request_scope_updates.sql | requests؛ source_message_id FK مؤجل |
| 15 | conversations.sql | requests/users/profiles |
| 16 | messages.sql | conversations/users؛ أضف FK المؤجل بعده |
| 17 | offers.sql | requests/profiles |
| 18 | offer_milestones.sql | offers |
| 19 | contracts.sql | offers/requests/projects/users/profiles |
| 20 | contract_signatures.sql | contracts/users |
| 21 | contract_events.sql | contracts/users |
| 22 | contract_stages.sql | contracts |
| 23 | stage_updates.sql | stages/users |
| 24 | stage_update_photos.sql | updates |
| 25 | change_agreements.sql | contracts/users |
| 26 | reviews.sql | contracts/users/profiles |
| 27 | disputes.sql | contracts/users |
| 28 | admin_records.sql | users.user_id؛ هدف متعدد الأنواع مع تحقق؛ old/new JSONB |

ثم المراجع seeders: categories_seed.sql, services_seed.sql, governorates_seed.sql, directorates_seed.sql بحسب الاعتمادية (4/16/6/27)؛ تطابق أسماء/IDs مع Laravel ReferenceDataSeeder. أضف الحوكمة والفهارس بعد الجداول المعنية. لا يوجد جدول owners/locations/service_providers أو admin_audit_logs ضمن R2.

## ملفات الحوكمة في قاعدة الاختبار

بعد إنشاء الجداول المعنية، شغّل كل ملف مرة واحدة عند تجهيز قاعدة اختبار مستقلة. المسارات أدناه تبدأ من `database/sql/`.

| الملف | الجداول المطلوبة |
|---|---|
| [governance/users_role_governance.sql](governance/users_role_governance.sql) | `users` |
| [governance/projects_ownership_governance.sql](governance/projects_ownership_governance.sql) | `projects` و`users` و`service_requests` |
| [governance/projects_location_governance.sql](governance/projects_location_governance.sql) | `projects` و`service_requests` |
| [governance/request_scope_updates_governance.sql](governance/request_scope_updates_governance.sql) | `request_scope_updates` |
| [governance/admin_records_governance.sql](governance/admin_records_governance.sql) | `admin_records` |
| [governance/admin_records_insert_governance.sql](governance/admin_records_insert_governance.sql) | `admin_records` و`users` |
| [governance/admin_records_target_governance.sql](governance/admin_records_target_governance.sql) | `admin_records` وجدول الهدف عند تسجيل الإجراء |
| [governance/offers_governance.sql](governance/offers_governance.sql) | `offers` و`service_requests` و`pro_profiles` و`users` |
| [governance/contracts_governance.sql](governance/contracts_governance.sql) | بعد إنشاء العقود والتوقيعات وملفات المهنيين والعروض والطلبات |
| [governance/contract_events_governance.sql](governance/contract_events_governance.sql) | `contract_events` و`contract_signatures` |

عند تجهيز قاعدة اختبار مستقلة، نفّذ ملفات الجداول 17 إلى 21 بالترتيب، ثم ملفات الحوكمة الثلاثة أعلاه. ينشئ ملف العقود فهرسًا فريدًا على `service_requests(id, project_id, owner_id)` لدعم المفتاح الأجنبي المركب. عند قبول عرض، اقفل الطلب ثم حدّث العرض وأنشئ العقد في معاملة واحدة. احفظ توقيع كل طرف قبل تفعيل العقد.

## فروقات R2 المطلوب تنفيذها
- users: دور واحد، المالك active فور التسجيل، المدير بإجراء إداري؛ pro_profiles pending مسموح.
- projects: حقول جديدة وتصنيف، + فهرس idx_projects_location_lookup.
- service_requests: title + FK(project_id,owner_id) وFK(service_id,category_id)، إزالة site fields بعد ترحيل آمن؛ CHECK direct/published؛ idx_service_requests_matching(visibility,status,category_id,service_id,project_id).
- admin_records: تصحيح users.id → users.user_id وتوحيد id/action_type/target_type/target_id؛ JSONB old_values/new_values، append-only، رفض UPDATE/DELETE/TRUNCATE لحساب التطبيق.
- مشغلات منع العبث وتغيير النطاق وتحديث التقييم، التفرد وقيد عرض مقبول واحد وفق `DATABASE_SCHEMA_PLAN.md`. احفظ التوقيعات والسجلات التاريخية.
- يوجد 22 ملفًا لتعريف الجداول حتى إضافة المجموعة الثالثة؛ هذه القائمة 28 **مستهدفة**، ليست إثبات أن كل ملف أُنشئ. لا تُسقط بيانات حقيقية؛ افحص قاعدة اختبار فقط. سلّم تقرير SQL↔Migration وERD محدّث + seed/constraints/indexes tests.
