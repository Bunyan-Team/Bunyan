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
   git clone https://github.com/GraduationProject-Bunyan/Bunyan.git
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
- [`docs/DATABASE_SCHEMA_PLAN.md`](./docs/DATABASE_SCHEMA_PLAN.md) — المخطط القياسي الكامل لقاعدة البيانات (`18` جدولاً) والبيانات الأولية المطلوبة.
- [`docs/BACKEND_LARAVEL_ROADMAP.md`](./docs/BACKEND_LARAVEL_ROADMAP.md) — خارطة بناء الـ `API` ولوحة الإدارة على `Laravel` عبر `4` دفعات.
- [`docs/bunyan_design_catalog.html`](./docs/bunyan_design_catalog.html) — كتالوج الهوية اللونية والخطوط.
