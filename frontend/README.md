# مساحة عمل Frontend — Flutter Mobile & Web | R2 (Issue #3)

**المسؤول:** @Ali778673009؛ الفرع `frontend`؛ جميع واجهات المالك والمهني (01–14) ولوحة الإدارة (15) بـ Flutter Web. لا اتصال مباشر بـ PostgreSQL.
- [عقد API V1](../docs/API_CONTRACT_V1.md) · [دليل المصادقة](../docs/AUTH_LARAVEL_API_GUIDE.md) · [المعمارية](../docs/UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md) · [مخطط DB](../docs/DATABASE_SCHEMA_PLAN.md)
- [تحليل UX](../docs/UI_UX_ANALYSIS_AND_AUDIT.md) · [كتالوج الهوية](../docs/bunyan_design_catalog.html).

## مهام Frontend
1. UserModel/UserRole يقرأ system_role=owner/provider/admin (دور واحد يختار عند التسجيل فقط). لا اختيار admin عام، ولا تبديل الدور في AdaptiveShell. owner active، provider pending مع تبويب أعمالي لإكمال الملف حتى verified، rejected/suspended رسائل منع.
2. استبدال الاعتماد على mock/local state للصلاحيات بـdata.user وpro_profile وpermissions من API؛ IDs strings، JSON snake_case، enums الموثقة، errors arrays/code وmeta.page، محول legacy مؤقت وفق العقد.
3. اختيار المحافظة أولًا ثم المديرية من API؛ reset عند تغيير المحافظة؛ لا إعادة اختيار موقع عند إنشاء طلب مرتبط بمشروع، عرض location موروث قراءة فقط. نموذج المشروع title/description/project_type/address_note وتصنيف small,medium,residential_complex,villa,other. الطلب title/description/category_id/service_id/quick_specs/visibility/target_pro_id؛ لا ترسل owner_id/status/site fields.
4. direct لمهني مؤهل وpublished بلا target، ترقية على نفس ID، تحديث scope_version وحالة العرض؛ فصل المحادثات ومرفقاتها، منع تصرف المستخدم عند 409 أو 403.
5. Admin web يعرض طابور التوثيق والحسابات وقرارات النزاع وسجل الإدارة الجديد للقراءة فقط؛ لا أسرار في روابط الملفات. القوائم/التقييمات والعقود والتوقيعات والمراحل حسب العقد.
6. احتفظ بالهوية البصرية IBM Plex Sans Arabic (#16324F / #C4623A / #F7F5F2) وتصميم AdaptiveShell؛ اربط الشاشات التي كانت محلية بالخادم تدريجيًا. لا تعتبر شاشة جاهزة وظيفيًا قبل نجاح اختبار API والمصادقة والسياسة.

## التشغيل والتحقق
```bash
git switch frontend
git pull --ff-only origin frontend
cd frontend
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```
README السابق وثّق اختبار الشاشات 01–07، وليس اختبار تكامل R2. تُعاد الاختبارات وjourneys المشتركة وfixtures JSON بعد تنفيذ API؛ حالة التنفيذ لا تزال منفصلة عن التصميم.
