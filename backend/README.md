# مساحة عمل Backend — Laravel RESTful APIs | R2 (Issue #1)

**المسؤول:** @engmalsayedit-rgb؛ الفرع `backend`؛ العمل البرمجي داخل `backend/` فقط. الواجهات المرئية ولوحة المدير في Flutter Web، لا Blade/Filament. 
- [خطة التنفيذ](../docs/BACKEND_LARAVEL_ROADMAP.md) · [مخطط 28 جدولًا](../docs/DATABASE_SCHEMA_PLAN.md) · [عقد API V1](../docs/API_CONTRACT_V1.md) · [المعمارية](../docs/UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md)
- [تقرير التكامل الفعلي/المستهدف](https://github.com/Bunyan-Team/Bunyan/blob/backend/backend/API_UNIFICATION_REPORT.md) · [قائمة التحقق](https://github.com/Bunyan-Team/Bunyan/blob/backend/backend/API_CONTRACT_CHECKLIST.md).

## مهام Backend
1. مراجعة Migrations القديمة (16 جدول نطاق) والتنسيق مع Database لإعداد ترحيل آمن للـ28، لا حذف بيانات، Laravel Migrations المصدر التنفيذي.
2. إعداد Models / Resources / Requests / Policies / Services / Enums / Transactions متطابقة؛ User.user_id؛ pro_profiles؛ no owners؛ دور واحد وحالات الحساب والتوثيق.
3. projects موسع، service_requests موقع موروث مع FK المالك والفئة، admin_records append-only مع old/new values. اجعل هوية المالك/المهني من التوكن وقرارات الإدارة في نفس transaction.
4. توحيد /api/v1 وDTO/JSON وHTTP codes/permissions مع عقد Flutter، مصادقة ومراجع ثم ملف مهني/دليل ثم طلبات/عروض ثم عقود/تنفيذ؛ لا توثّق مسارًا بأنه جاهز إلا بعد الاختبار.
5. تحقق PostgreSQL منفصلة، route:list، Feature/Unit tests، contract fixtures مشتركة، PR للمراجعة.

```bash
git switch backend
git pull --ff-only origin backend
cd backend
php artisan migrate:status
php artisan route:list --path=api/v1
```
لا تشغيل migrate:fresh على قاعدة تحتوي بيانات. تحديث التوثيق R2 ليس تحديثًا للمigrations أو الكود؛ نتائج الاختبارات السابقة تاريخية وليست قبولًا لهذا العقد.
