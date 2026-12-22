# بُنيان للإنشاء والتعمير (BUNYAN) — المستودع الرسمي لمشروع التخرج

منصة وتطبيق ذكي متعدد المنصات (موبايل + ويب متجاوب) لإدارة رحلة بناء العقار في السوق اليمني، من مرحلة اكتشاف المهنيين الموثقين وطلب الخدمة، مروراً بعروض الأسعار والعقود والتوقيع الإلكتروني المزدوج، وحتى متابعة مراحل التنفيذ (`0%–100%`) والاستلام والتقييم.

---

## المعمارية التقنية للفريق
| الطبقة | التقنية | المجلد داخل المستودع |
| :--- | :--- | :--- |
| **جميع الواجهات الأمامية + لوحة المدير (`Front-end`)** | `Flutter & Dart (Mobile + Web)` | [`frontend/`](./frontend/) |
| **الخلفية البرمجية والـ APIs (`Backend`)** | `PHP / Laravel (RESTful JSON APIs + Admin Policies)` | [`backend/`](./backend/) |
| **قاعدة البيانات (`Database`)** | `PostgreSQL` | [`database/`](./database/) |
| **التوثيق والتحليل المرجعي المشترك** | `Markdown / HTML / Mermaid` | [`docs/`](./docs/) |

---

## المرجع المشترك المعتمد R2 (2026-12-22)

- 28 جدولًا فقط لنطاق الأعمال، Laravel Migrations مصدر التنفيذ، PostgreSQL SQL مرجع مطابق. `users.user_id`، دور واحد owner/provider/admin؛ owner active، provider pending_approval حتى التوثيق؛ إنشاء المدير بإجراء إداري محمي لا تسجيل عام.
- اعتماد `pro_profiles` ومعرض الأعمال؛ `projects` حقول description/project_type/address_note وأنواع small,medium,residential_complex,villa,other؛ `service_requests` يحتفظ owner_id/category_id ويرث الموقع من المشروع ويطبق direct/published؛ `admin_records` سجل append-only مع old_values/new_values دون أسرار.
- Flutter Mobile/Web Admin يستهلك API V1 فقط. المسارات والحقول وحالات HTTP/JSON في [API_CONTRACT_V1.md](./docs/API_CONTRACT_V1.md)، [القرار المعماري](./docs/UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md)، [التوصيات](./docs/ARCHITECTURE_REVIEW_R2.md).
- **حالة التنفيذ:** توحيد هذه الوثائق لا يعني أن SQL أو Migrations أو endpoints أو Flutter متطابقة حاليًا. يجب اجتياز الاختبارات والـPRs الخاصة بالتنفيذ قبل إعلان التوافق.

## تقسيم العمل والفروع المستقلة على GitHub

لضمان عمل الأعضاء بالتوازي دون أي تعارض في الملفات، يعمل كل عضو حصراً داخل **فرعه المخصّص ومجلده المخصّص**، ويُمنع الدفع المباشر إلى `main` (يُدمج العمل عبر `Pull Request` بعد المراجعة):

| العضو / الحساب | المهمة الرسمية (`Issue`) | الفرع المخصّص (`Branch`) | المجلد الذي يعمل داخله | الدليل المرجعي المباشر |
| :--- | :--- | :--- | :--- | :--- |
| **علي داهم (`@Ali778673009`)** | **Issue `#3`** (`Front-end`) | `frontend` | [`frontend/`](./frontend/) | [`docs/UI_UX_ANALYSIS_AND_AUDIT.md`](./docs/UI_UX_ANALYSIS_AND_AUDIT.md) |
| **محمد إسماعيل (`@engmalsayedit-rgb`)** | **Issue `#1`** (`Backend`) | `backend` | [`backend/`](./backend/) | [`docs/BACKEND_LARAVEL_ROADMAP.md`](./docs/BACKEND_LARAVEL_ROADMAP.md) |
| **أحمد علي عبيد (`@ahmedobeed339-cmyk`)** | **Issue `#4`** (`DataBase`) | `database` | [`database/`](./database/) | [`docs/DATABASE_SCHEMA_PLAN.md`](./docs/DATABASE_SCHEMA_PLAN.md) |

---

## طريقة العمل اليومية لكل عضو (أوامر Git)

1. **الاستنساخ لأول مرة:**
   ```bash
   git clone https://github.com/Bunyan-Team/Bunyan.git
   cd Bunyan
   ```
2. **الدخول إلى فرعك المخصص (مثال: `backend` أو `database` أو `frontend`):**
   ```bash
   git checkout <your-branch-name>
   git pull origin <your-branch-name>
   ```
3. **جلب آخر التحديثات المرجعية من `main` قبل البدء أو قبل الـ PR:**
   ```bash
   git fetch origin
   git merge origin/main
   ```
4. **حفظ ورفع التعديلات على فرعك فقط:**
   ```bash
   git add .
   git commit -m "feat(scope): clear description (#issue_number)"
   git push origin <your-branch-name>
   ```
5. **عند إتمام دفعة جاهزة ومفحوصة:** افتح **Pull Request** من فرعك إلى `main` واطلب مراجعة `@engmalsayedit-rgb` وبقية الفريق.

---

## المراجع والملفات التوثيقية في `docs/`
- [`docs/README.md`](./docs/README.md) — الفهرس العام وجدول تقدم شاشات النظام (`01–14`).
- [`docs/UI_UX_ANALYSIS_AND_AUDIT.md`](./docs/UI_UX_ANALYSIS_AND_AUDIT.md) — الدراسة الكاملة للواجهات ومقارنة `Houzz` و`Houzz Pro`.
- [`docs/DATABASE_SCHEMA_PLAN.md`](./docs/DATABASE_SCHEMA_PLAN.md) — المخطط القياسي الكامل لقاعدة البيانات (`28` جدولًا — R2) والبيانات الأولية المطلوبة.
- [`docs/BACKEND_LARAVEL_ROADMAP.md`](./docs/BACKEND_LARAVEL_ROADMAP.md) — خارطة بناء الـ `API` على Laravel عبر دفعات التنفيذ؛ لوحة الإدارة في Flutter.
- [`docs/API_CONTRACT_V1.md`](./docs/API_CONTRACT_V1.md) — العقد الموحد للحقول والمسارات واستجابات JSON.
- [`docs/UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md`](./docs/UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md) — القرارات المعمارية والأسماء.
- [`docs/ARCHITECTURE_REVIEW_R2.md`](./docs/ARCHITECTURE_REVIEW_R2.md) — القرارات والتوصيات غير المعتمدة والتدقيق.
- [`docs/AUTH_LARAVEL_API_GUIDE.md`](./docs/AUTH_LARAVEL_API_GUIDE.md) — تدفقات الحسابات والمصادقة.
- [`docs/bunyan_design_catalog.html`](./docs/bunyan_design_catalog.html) — كتالوج الهوية اللونية والخطوط.

## بوابة التسليم المشتركة
- Backend: Migrations/Models/Policies/Resources/Feature Tests مطابقة للعقد؛ التقرير [API_UNIFICATION_REPORT.md](https://github.com/Bunyan-Team/Bunyan/blob/backend/backend/API_UNIFICATION_REPORT.md).
- Database: ERD وSQL/Seeders مطابقة لكل Migration، 28 جدول نطاق، تحقق القيود والفهارس ورفض تعارض المواقع والمالك والفئة.
- Frontend: DTO/Enums/API Client وحالات الحساب والانتقال بين الشاشات وValidation وFlutter tests؛ لا وصول مباشر لقاعدة البيانات.
- قبل دمج الكود راجع التغييرات الكاسرة مع الفريق، ولا تستخدم `migrate:fresh` أو `DROP CASCADE` على بيانات فعلية.
