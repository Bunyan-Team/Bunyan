# التسجيل والدخول في Backend بُنيان

هذه الدفعة تربط تسجيل الحساب والدخول بالبريد واستعادة الجلسة والخروج بـ Laravel Sanctum. صيغة التسجيل هنا مبنية على مخطط الحوكمة الحالي الذي يتطلب الاسم والهاتف والموافقة على الشروط عند إنشاء الحساب.

## أين يوجد الكود

| الملف | وظيفته |
| --- | --- |
| `routes/api.php` | يسجّل المسارات ويحدد أيها عام وأيها محمي بـ `auth:sanctum`. Laravel يضيف البادئة `/api` من إعداد التوجيه. |
| `app/Http/Controllers/Api/V1/AuthController.php` | يتحقق من المدخلات، ينشئ الحساب، يفحص كلمة المرور وحالة الحساب، ويصدر رمز الجلسة أو يلغيه. |
| `app/Models/User.php` | النموذج الموجود مسبقًا يربط المفتاح `user_id` ويشفّر كلمة المرور تلقائيًا عند حفظها في `password_hash`. |
| `tests/Feature/EmailAuthApiTest.php` | يرسل طلبات HTTP إلى المسارات ويختبر رموز Sanctum على PostgreSQL. |

## التشغيل المحلي

نفّذ الأوامر التالية من جذر المستودع. تأكد أولًا أن ملف `.env` داخل `backend` يشير إلى قاعدة التطوير. على قاعدة قائمة، راجع [دليل ترقية PostgreSQL](POSTGRESQL_GOVERNANCE_UPGRADE.md) لتجهيز البيانات قبل تشغيل الهجرات.

```cmd
cd backend
php artisan migrate:status
php artisan route:list --path=api/v1/auth
php artisan serve --host=127.0.0.1 --port=8000
```

في قاعدة تطوير فارغة، طبّق الهجرات أولًا بالأمر `php artisan migrate`. يصبح عنوان الـAPI في المتصفح على الجهاز نفسه `http://127.0.0.1:8000/api/v1`. في محاكي Android القياسي استخدم `http://10.0.2.2:8000/api/v1`.

ينشئ `BunyanSeeder` المدير التجريبي في بيئتَي التطوير المحلي والاختبار. إذا سبق زرع هذا الحساب في بيئة مشتركة، غيّر بيانات دخوله أو أوقفه قبل إتاحة واجهة الدخول فيها.

## أمثلة يتفق عليها Backend وFlutter

أرسل `Accept: application/json`، وأضف `Content-Type: application/json` للطلبات التي تحمل JSON. استخدم `Authorization: Bearer <token>` في `me` و`logout`.

### التسجيل

`POST /api/v1/auth/register`

```json
{
  "full_name": "أحمد علي",
  "email": "owner@example.test",
  "phone": "+967771234567",
  "password": "BunyanExample15!",
  "terms_accepted": true,
  "system_role": "owner"
}
```

الهاتف يُرسل كسلسلة رقمية مع علامة `+` اختيارية ومن دون مسافات. الدور `owner` هو الافتراضي، ويجوز اختيار `provider` للتسجيل العام. يحدد الخادم حالة الحساب. كلمة المرور الجديدة تبدأ من ثمانية أحرف وتخضع لحد BCrypt البالغ 72 بايت.

يرجع الخادم `201`. المثال التالي يعرض شكل الرد، والرمز وقته ومعرّف الحساب قيم توضيحية.

```json
{
  "token": "1|example-token",
  "token_type": "Bearer",
  "expires_at": "2027-01-11T09:00:00.000000Z",
  "user": {
    "id": 1,
    "full_name": "أحمد علي",
    "email": "owner@example.test",
    "phone": "+967771234567",
    "role": "owner",
    "account_status": "pending_approval",
    "has_owner_profile": false,
    "has_pro_profile": false
  }
}
```

### الدخول

`POST /api/v1/auth/login`

```json
{
  "email": "owner@example.test",
  "password": "BunyanExample15!"
}
```

يرجع `200` بنفس بنية رد التسجيل. رمز الجلسة صالح لمدة 30 يومًا. يستطيع الحساب `pending_approval` الاستعلام عن حالته والخروج. يعرض Flutter شاشة الانتظار، ويعيد تسجيل الدخول بعد أن يقرأ `active` عبر `me` للحصول على رمز الجلسة النشط. على المسارات التي ستُضاف للأعمال مثل إنشاء الطلب أن تتحقق أيضًا من حالة الحساب وصلاحية المالك على الخادم.

### استعادة الجلسة والخروج

| الطلب | الرد |
| --- | --- |
| `GET /api/v1/auth/me` مع الرمز | `200` مع الكائن `user` نفسه. يستدعيه Flutter عند فتح التطبيق. |
| `POST /api/v1/auth/logout` مع الرمز | `200` مع رسالة نجاح وإلغاء الرمز الحالي. يمسح Flutter الرمز المخزّن للجلسة. |

| الحالة | ما تعالجه الواجهة |
| --- | --- |
| `401` | `invalid_credentials` عند كلمة مرور خاطئة، أو جلسة تحتاج دخولًا جديدًا عند رمز مفقود أو منتهي أو ملغى. |
| `403` | `account_suspended` أو `account_rejected`، بحسب حالة الحساب. |
| `422` | اعرض رسائل الحقول من `errors`، مثل بريد أو هاتف مكرر. |
| `429` | اعرض رسالة انتظار بعد تجاوز عدد محاولات التسجيل أو الدخول. |

## اختبار الدفعة

من مجلد `backend`، اضبط اتصال PostgreSQL للاختبار بحيث يستخدم قاعدة مخصّصة باسم `bunyan_dbs_test`، ثم شغّل الأمر التالي. اختبارات `RefreshDatabase` تعيد بناء قاعدة الاختبار.

```cmd
php artisan test --filter=EmailAuthApiTest
```
