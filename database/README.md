# مساحة عمل Database — PostgreSQL | R2 (Issue #4)

**المسؤول:** @ahmedobeed339-cmyk؛ الفرع `database`؛ ملفات SQL وERD وSeeders في `database/`.
- [الخطة الرسمية 28 جدولًا](../docs/DATABASE_SCHEMA_PLAN.md) · [المعمارية](../docs/UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md) · [عقد API V1](../docs/API_CONTRACT_V1.md) · [التوصيات](../docs/ARCHITECTURE_REVIEW_R2.md)
- [ترتيب الملفات](https://github.com/Bunyan-Team/Bunyan/blob/database/database/sql/00_SQL_EXECUTION_ORDER.md)

## مهام Database
1. راجع الـ15 SQL الموجودة في الفرع وأكمل/طابق الـ28 المستهدفة مع Laravel Migrations؛ لا تعلن تنفيذًا بناءً على عدد الملفات. لا owners/locations/service_providers موازية.
2. users.user_id؛ دور واحد owner/provider/admin؛ owner active، provider pending_approval ويكمل pro_profiles قبل التوثيق.
3. projects: title/description/project_type/address_note؛ نوع small,medium,residential_complex,villa,other؛ FK موقع مركب. service_requests: title/owner_id/category_id، FK المركب للمالك والفئة، موقع موروث، CHECK direct/published. قبل حذف أعمدة الموقع القديمة افحص واحفظ الفروقات.
4. admin_records: تصحيح FK users.user_id، id/action_type/target_type/target_id، old_values/new_values JSONB، تحقق المدير والهدف ومنع التعديل والحذف. قيد الأدوار والحالات وON DELETE RESTRICT، حفظ التوقيعات والأحداث.
5. راجع الفهارس R2 والـTriggers والـSeeders (4 فئات/16 خدمة/6 محافظات/27 مديرية). حدّث ERD وSQL execution order؛ سلّم diff مقابل Migrations مع اختبارات constraints/indexes وEXPLAIN.
6. Migrations المصدر التنفيذي الوحيد؛ SQL مرجع للمراجعة واختبار نسخة منفصلة لا يشغّل فوق schema المهاجر. لا DROP أو migrate:fresh أو CASCADE على بيانات فعلية.
```bash
git switch database
git pull --ff-only origin database
```
تحديث التوثيق فقط؛ التنفيذ والاختبار مهمة لاحقة في PR مستقل.
