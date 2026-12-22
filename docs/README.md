# فهرس الوثائق الهندسية المشتركة — بُنيان R2 (2026-12-22)

هذه الوثائق نسخ مرجعية متطابقة في main وbackend وfrontend وdatabase؛ التنفيذ في فرعه المخصص. لم يتم تعديل الكود أو اختبار مخطط R2 في هذا التحديث.

| الوثيقة | دورها |
|---|---|
| [UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md](./UNIFIED_TERMINOLOGY_AND_ARCHITECTURE.md) | قرارات 28 جدولًا، ملكية ودور واحد وحوكمة |
| [DATABASE_SCHEMA_PLAN.md](./DATABASE_SCHEMA_PLAN.md) | جميع الجداول والقيود والفهارس والـSeeders |
| [API_CONTRACT_V1.md](./API_CONTRACT_V1.md) | REST API, DTO, HTTP codes, JSON examples بين Backend وFrontend |
| [AUTH_LARAVEL_API_GUIDE.md](./AUTH_LARAVEL_API_GUIDE.md) | خطوات التسجيل واعتماد المهني والمصادقة |
| [BACKEND_LARAVEL_ROADMAP.md](./BACKEND_LARAVEL_ROADMAP.md) | وحدات Backend وتسلسل التنفيذ |
| [ARCHITECTURE_REVIEW_R2.md](./ARCHITECTURE_REVIEW_R2.md) | القرارات المعتمدة، توصيات الأمان/تنقيب البيانات وما يحتاج موافقة |
| [UI_UX_ANALYSIS_AND_AUDIT.md](./UI_UX_ANALYSIS_AND_AUDIT.md) | دراسة واجهات 01–15 / الهوية؛ قراءة مع قواعد R2 |
| [bunyan_design_catalog.html](./bunyan_design_catalog.html) | الهوية البصرية |
| [تقرير توحيد API](https://github.com/Bunyan-Team/Bunyan/blob/backend/backend/API_UNIFICATION_REPORT.md) | فروقات التنفيذ الحالي والهدف والمهمات |
| [ترتيب SQL](https://github.com/Bunyan-Team/Bunyan/blob/database/database/sql/00_SQL_EXECUTION_ORDER.md) | 28 ملفات مرجعية واختبارات |

## رحلة النظام وحالة العمل
| المحطة | الشاشات | هدف التكامل |
|---|---|---|
| 1 | 01–05 | تسجيل ودور واحد وإعداد المهني |
| 2 | 06–07 | الدليل والملف/المعرض |
| 3 | 08–09 | مشروع → طلب مباشر/منشور → توصية ومحادثة |
| 4 | 10–11 | العروض والعقود والتوقيع |
| 5 | 12–15 | مراحل التنفيذ والتغيير والتقييم والنزاعات ولوحة المدير |

الوثائق السابقة سجلت تقدم UI واختبارات backend على المخطط السابق. لا نحدد نسب اكتمال R2 إلا بعد تشغيل اختبارات PostgreSQL/Laravel/Flutter وPRs مشتركة. 
