# قائمة تحقق تنفيذ API — R2 (Issue #1)

> **النسخة الجديدة مستهدفة؛ لا علامات اكتمال بناء على اختبارات المخطط القديم.** [العقد الموحد](../docs/API_CONTRACT_V1.md) | [تقرير الفروقات](./API_UNIFICATION_REPORT.md) | [خارطة التنفيذ](../docs/BACKEND_LARAVEL_ROADMAP.md).

## 0 — الترحيل
- [ ] نسخة احتياطية مستعادة + mapping الـ16 القديمة إلى 28؛ فحص بيانات المالك/الخدمة/الموقع؛ خطة ترحيل forward-only آمنة.
- [ ] Migrations تطابق 28 SQL مع Database، FK user_id، القيود المركبة، الفهارس R2، Seeders 4/16/6/27.
- [ ] User.user_id، Models الجديدة، ApiResponse/Resource مطابقان لعقد R2؛ tests/fixtures مشتركة.
## 1 — المصادقة والمراجع
- [ ] register/login/auth/me/logout: owner active؛ provider pending يستطيع إكمال الملف؛ رفض admin وrole change.
- [ ] Google/profile/forgot-password/reset-password آمنة، حالة الحساب مع كل request.
- [ ] /governorates و/governorates/{id}/directorates و/lookups/categories و/lookups/categories/{id}/services.
## 2 — المهني والتوثيق
- [ ] /pro/profile و/documents و/submit-verification، مناطق التغطية والخدمات، portfolio، /pros، فلترة وتفسير التوصية.
- [ ] /admin/verifications، /admin/providers/{id}/approve/reject/request-completion، users suspend/reactivate، admin_records append-only.
## 3 — المشاريع والطلبات
- [ ] مشاريع: حقول R2، حالات active/completed/archived؛ Policy الملكية، لا تغيير موقع غير آمن.
- [ ] /projects/{id}/service-requests، /service-requests/{id}/publish/cancel/scope-clarifications/attachments/recommendations، /pro/leads مشتق.
- [ ] FK مالك/فئة، direct target مطلوب/published null؛ inherited location؛ private attachments/messages؛ المحادثة 1-to-1.
## 4 — العروض والعقود والتنفيذ
- [ ] offers create/edit/reconfirm/withdraw/accept مع قفل scope والتزامن.
- [ ] contracts sign، PDF وSHA-256، stages updates/handover، change-agreements، close/terminate/disputes/reviews/reply.
- [ ] /admin/disputes resolve و/audit-logs readonly، اختبار rating counter وأحداث العقود والتدقيق.
## 5 — تكامل Laravel ↔ Flutter
- [ ] snake_case وIDs strings وdata.user/pro_profile/permissions، success/meta + error code/errors، HTTP 401/403/409/422/429.
- [ ] route:list + migrate:status + feature tests في قاعدة منفصلة (لا migrate:fresh على بيانات فعلية)، contract fixtures وflutter analyze/test.
- [ ] مراجعة نتائج الاختبار الفعلية وPRs؛ لا اعتماد endpoint لم يختبر.
