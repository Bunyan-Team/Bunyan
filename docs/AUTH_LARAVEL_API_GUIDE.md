# دليل ربط المصادقة مع Laravel وFlutter — R2

> المرجع الملزم [API_CONTRACT_V1.md](./API_CONTRACT_V1.md) `5.1 و`6. مخطط R2 معتمد اكتمل توثيقه، لا يعني أن كل endpoint يعمل حاليًا. أية أمثلة قديمة لـowners/service_providers/role أو profile أُلغيت في العقد المستهدف.

| شاشة | مسار Flutter | وظيفة |
|---|---|---|
| 02 بوابة الدخول | lib/ui/features/auth/views/auth_gateway_screen.dart | البريد أو Google؛ حفظ Return-to-Intent |
| 03 الدخول/التسجيل | lib/ui/features/auth/views/email_auth_screen.dart | register/login/forgot/reset |
| 04 اختيار الاستخدام | lib/ui/features/auth/views/usage_selection_screen.dart | اختيار owner أو provider مرة واحدة أثناء التسجيل فقط؛ لا admin ولا تبديل دور |
| الجلسة | lib/ui/features/auth/view_models/auth_session_controller.dart | قراءة data.user, system_role, account_status, pro_profile, permissions من الخادم |
| 05 إعداد المهني | lib/ui/features/pro_setup/ | provider pending مسموح بإكمال الملف والوثائق؛ لا عرض قبل active+verified+can_submit_bids |

```mermaid
flowchart TD
    A[Register / Google verified] --> B{اختيار الدور مرة واحدة}
    B -->|owner| U[users: active]
    B -->|provider| V[users: pending_approval]
    U --> P[إنشاء المشاريع والطلبات]
    V --> F[pro_profiles: draft]
    F --> S[submit verification: pending_review]
    S --> D{قرار إداري موثق}
    D -->|approve| W[active + verified + can_submit_bids]
    D -->|completion| N[needs_completion / pending_approval]
    D -->|reject| X[rejected: لا صلاحية أعمال]
    N --> F
```

## واجهات المصادقة
- `POST /api/v1/auth/register` مع full_name,email,phone,password,system_role,terms_accepted=true. Role اختيار owner/provider فقط، لا حقول حالة من العميل. الخادم يطبق حالة owner active مباشرة، provider pending_approval؛ JWT ليس جزءًا من العقد: Sanctum Bearer token.
- `POST /api/v1/auth/login` email,password؛ بيانات الحساب داخل data.user، token/token_type/expires_at داخل data.
- `GET /api/v1/auth/me` data.user نفسه، token لا يرجع. بعد اعتماد مهني، تحديث me وإعادة مصادقة إذا كان الرمز محدودًا. `POST /api/v1/auth/logout` إلغاء الرمز الحالي ومسحه محليًا.
- `POST /api/v1/auth/google` id_token موثق من Google بواسطة الخادم؛ عند أول تسجيل إكمال الدور والهاتف والشروط قبل إنشاء حساب صالح. لا إنشاء حساب admin عام ولا حساب ناقص الدور.
- `PATCH /api/v1/auth/profile` تعديل المعلومات المسموحة فقط، لا status/role، وforgot-password/reset-password عبر المسارات في العقد. المدير ينشأ بإجراء تأسيس/إداري مقيد، لا استخدام seed تجريبي في production.
- Token محفوظ بأمان، لا يُسجل في log ولا يوضع في URL؛ لا تثق في local mock لإعطاء صلاحية أو موافقة.
- الأخطاء 401/403/422/429 وآلية code وفق العقد، مع محول انتقال من error_code القديم إذا لزم. حقول errors مصفوفات رسائل، status_reason يخرجه الخادم ضمن الموارد المصرح بها. كل معرف JSON نص.
- أمثلة JSON الكاملة للتسجيل وme موجودة في [العقد](./API_CONTRACT_V1.md#6-dto-أمثلة-تنفيذية-كاملة). مثال فشل:
```json
{"success":false,"message":"لا يمكن تسجيل حساب إداري من التطبيق العام","code":"VALIDATION_ERROR","errors":{"system_role":["الدور غير متاح للتسجيل العام"]}}
```

## قبول التنفيذ
- owner active فورًا، provider pending يستطيع إكمال/رفع وثائقه، رفض admin registration، رفض تغيير الدور في profile، لا عرض أو دليل قبل الاعتماد. suspended/rejected تُمنع صلاحيات الأعمال وفق Policy.
- مراجعة UserResource، AuthController، ApiResponse، AuthSessionController/Dart serializers؛ دعم id string وnull، لا profile مالك أو has_owner_profile.
- اختبار تكامل Flutter + Laravel/PostgreSQL على قاعدة اختبار منفصلة، لا اعتبار اختبارات قديمة إثباتًا لـ R2.
