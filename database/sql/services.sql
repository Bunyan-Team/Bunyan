
CREATE TABLE public.services (
    id SERIAL PRIMARY KEY,
    category_id VARCHAR(30) NOT NULL
        REFERENCES public.categories(id)
        ON DELETE RESTRICT,
    title_ar VARCHAR(200) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- Engineering services
INSERT INTO public.services (category_id, title_ar) VALUES
('engineering', 'تصميم مخططات معمارية وإنشائية'),
('engineering', 'إشراف هندسي ميداني على التنفيذ'),
('engineering', 'فحص وتقييم هندسي لمبنى قائم'),
('engineering', 'حصر كميات ومواصفات فنية');

-- Contracting services
INSERT INTO public.services (category_id, title_ar) VALUES
('contracting', 'بناء عظم أو تسليم مفتاح'),
('contracting', 'ترميم وتوسعة مبنى سكني'),
('contracting', 'إصلاح تسربات الأسطح والعزل المائي'),
('contracting', 'تشطيبات متكاملة للواجهات والداخل');

-- Craftsmen services
INSERT INTO public.services (category_id, title_ar) VALUES
('craftsmen', 'تأسيس وصيانة الكهرباء المنزلية'),
('craftsmen', 'أعمال السباكة والتمديدات الصحية'),
('craftsmen', 'اللياسة والبلاط والسيراميك'),
('craftsmen', 'الدهانات والديكورات الجبسية والنجارة');

-- Materials services
INSERT INTO public.services (category_id, title_ar) VALUES
('materials', 'توريد حديد تسليح وإسمنت وخرسانة'),
('materials', 'توريد أحجار بناء وبلك وياجور'),
('materials', 'توريد مواد سباكة وكهرباء وإنارة'),
('materials', 'توريد بلاط ورخام وأخشاب بناء');
