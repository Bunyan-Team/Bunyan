INSERT INTO public.services (category_id, title_ar)
VALUES

    -- Engineering services
    ('engineering', 'تصميم مخططات معمارية وإنشائية'),
    ('engineering', 'إشراف هندسي ميداني على التنفيذ'),
    ('engineering', 'فحص وتقييم هندسي لمبنى قائم'),
    ('engineering', 'حصر كميات ومواصفات فنية'),

    -- Contracting services
    ('contracting', 'بناء عظم أو تسليم مفتاح'),
    ('contracting', 'ترميم وتوسعة مبنى سكني'),
    ('contracting', 'إصلاح تسربات الأسطح والعزل المائي'),
    ('contracting', 'تشطيبات متكاملة للواجهات والداخل'),

    -- Craftsmen services
    ('craftsmen', 'تأسيس وصيانة الكهرباء المنزلية'),
    ('craftsmen', 'أعمال السباكة والتمديدات الصحية'),
    ('craftsmen', 'اللياسة والبلاط والسيراميك'),
    ('craftsmen', 'الدهانات والديكورات الجبسية والنجارة'),

    -- Materials services
    ('materials', 'توريد حديد تسليح وإسمنت وخرسانة'),
    ('materials', 'توريد أحجار بناء وبلك وياجور'),
    ('materials', 'توريد مواد سباكة وكهرباء وإنارة'),
    ('materials', 'توريد بلاط ورخام وأخشاب بناء')

ON CONFLICT (category_id, title_ar) DO NOTHING;