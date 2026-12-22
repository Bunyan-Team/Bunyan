# التسجيل والدخول في Backend بُنيان — R2

> [!IMPORTANT]
> عقد الهدف هو [API_CONTRACT_V1.md](../docs/API_CONTRACT_V1.md)، ودليل الربط [AUTH_LARAVEL_API_GUIDE.md](../docs/AUTH_LARAVEL_API_GUIDE.md). الكود الحالي لم يُعدل أثناء توحيد التوثيق: register يضع المالك والمهني pending_approval ويعيد profile من النموذج القديم؛ هذا سلوك legacy مطلوب تصحيحه، لا معيار تصميم. [تقرير الفروقات](./API_UNIFICATION_REPORT.md).

## الكود الحالي الذي يحتاج التعديل
- [routes/api.php](./routes/api.php)، [AuthController](./app/Http/Controllers/Api/V1/AuthController.php)، [UserResource](./app/Http/Resources/UserResource.php)، [ApiResponse](./app/Traits/ApiResponse.php)، [User](./app/Models/User.php)، [EmailAuthApiTest](./tests/Feature/EmailAuthApiTest.php).
- عند التسجيل: full_name,email,phone,password,terms_accepted,system_role (owner/provider). owner active فورًا، provider pending_approval لكن يسمح بإكمال pro_profiles، لا admin عام ولا تغيير الدور. مدير عن إجراء إداري مقيد.
- register 201/login 200: success/message/data/meta، data.token/token_type/expires_at/user؛ GET /api/v1/auth/me 200: data.user. user_id نص؛ system_role, account_status, status_reason, pro_profile أو null, permissions. لا profile مالك/has_owner_profile أو password_hash.
- POST /api/v1/auth/logout 200 data:null؛ Google/forgot/reset/profile مسارات مستهدفة تحتاج تنفيذًا. 401/403/422/429 حسب code الموثق؛ لا error_code دائم إلى جانب code.
- أدر حالة الحساب وصلاحية التوكن مع كل request، أعد login بعد اعتماد المهني إذا كانت الجلسة محدودة؛ لا تحقق محلي فقط.

## تطوير واختبار آمن
```cmd
cd backend
php artisan migrate:status
php artisan route:list --path=api/v1
php artisan serve --host=127.0.0.1 --port=8000
php artisan test --filter=EmailAuthApiTest
```
قبل test تحقق أن قاعدة الاختبار منفصلة؛ RefreshDatabase قد يعيد البناء. لا تطبق Migrations القديمة على قاعدة R2 أو قاعدة فيها بيانات دون خطة ترحيل. الخادم المحلي http://127.0.0.1:8000/api/v1 (Android emulator المعتاد 10.0.2.2). لا حساب مدير تجريبي في production. راجع [دليل الترقية السابقة](./POSTGRESQL_GOVERNANCE_UPGRADE.md) بوصفه تاريخًا لا مسار R2 جاهزًا.
