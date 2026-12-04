# ترتيب تنفيذ ملفات قاعدة البيانات (`PostgreSQL`) — المهمة `#4`

مرجعك التصميمي الكامل للجداول والعلاقات والقيود هو: [`../../docs/DATABASE_SCHEMA_PLAN.md`](../../docs/DATABASE_SCHEMA_PLAN.md).

## تشغيل الجزء الحالي (الحسابات والمواقع)

على قاعدة PostgreSQL جديدة، شغّل `01_schema_core_and_pros.sql` لإنشاء `users` و`governorates` و`directorates`، ثم `04_indexes_and_seeders.sql` لتعبئة المحافظات والمديريات. يمكن إعادة تشغيل ملف البيانات الأولية.

ملف `bunyan_users_locations.sql` تفريغ للتصميم السابق؛ استبعده من ترتيب الإنشاء. إذا كانت القاعدة تحتوي على جدول المستخدمين السابق، يلزم ترحيل بياناته والتحقق من البريد والأدوار قبل اعتماد التصميم الجديد.

## الملفات المطلوب بناؤها بالترتيب داخل هذا المجلد (`database/sql/`)
1. **`01_schema_core_and_pros.sql`**
   - جداول: `users`, `governorates`, `directorates`, `categories`, `services`, `pro_profiles`, `pro_services`, `pro_service_areas`, `pro_portfolio_albums`, `pro_portfolio_photos`.
   - تضمين قيود `UNIQUE(user_id)` و`CHECK` لتغطية كامل المحافظة مقابل المديريات.
2. **`02_schema_requests_and_chats.sql`**
   - جداول: `projects`, `service_requests`, `service_request_attachments`, `request_scope_updates`, `conversations`, `messages`.
   - تضمين قيد `UNIQUE(service_request_id, pro_profile_id)` لحفظ سرية المحادثة (`1-to-1`).
3. **`03_schema_offers_contracts_execution.sql`**
   - جداول: `offers`, `offer_milestones`, `contracts`, `contract_signatures`, `contract_events`, `contract_stages`, `stage_updates`, `stage_update_photos`, `change_agreements`, `reviews`, `disputes`, `admin_audit_logs`.
   - تضمين قيود `UNIQUE(offer_id)` في `contracts`، و`UNIQUE(contract_id, signer_role)` في `contract_signatures`، و`UNIQUE(contract_id)` في `reviews`، وسياسات `ON DELETE RESTRICT`.
4. **`04_indexes_and_seeders.sql`**
   - الفهارس المركبة لتسريع الدليل ومحرك التوصية (`idx_pro_profiles_directory`, `idx_pro_service_areas_lookup`, ...).
   - البيانات الأولية الثابتة المطابقة لـ `Flutter`: الفئات الـ 4 (`engineering, contracting, craftsmen, materials`) والخدمات الـ 16 + المحافظات والمديريات (`amanat_alasimah` بمديرياتها الـ 10 + `sanaa_gov, aden, taiz, ibb, hadhramaut`).

## ضع مخطط الـ ERD داخل:
- `database/erd/` (صورة PNG/SVG أو ملف `.dbml` / `.sql`).
