BEGIN;

INSERT INTO public.governorates (id, name_ar, sort_order)
VALUES
    ('amanat_alasimah', 'أمانة العاصمة', 1),
    ('sanaa_gov', 'محافظة صنعاء', 2),
    ('aden', 'عدن', 3),
    ('taiz', 'تعز', 4),
    ('ibb', 'إب', 5),
    ('hadhramaut', 'حضرموت', 6)
ON CONFLICT (id) DO UPDATE SET
    name_ar = EXCLUDED.name_ar,
    sort_order = EXCLUDED.sort_order;

INSERT INTO public.directorates (id, governorate_id, name_ar, sort_order)
VALUES
    ('sabain', 'amanat_alasimah', 'السبعين', 1),
    ('maeen', 'amanat_alasimah', 'معين', 2),
    ('wahdah', 'amanat_alasimah', 'الوحدة', 3),
    ('safiyah', 'amanat_alasimah', 'الصافية', 4),
    ('thawrah', 'amanat_alasimah', 'الثورة', 5),
    ('tahrir', 'amanat_alasimah', 'التحرير', 6),
    ('azal', 'amanat_alasimah', 'آزال', 7),
    ('shuub', 'amanat_alasimah', 'شعوب', 8),
    ('old_sanaa', 'amanat_alasimah', 'صنعاء القديمة', 9),
    ('bani_alharith', 'amanat_alasimah', 'بني الحارث', 10),
    ('sanhan', 'sanaa_gov', 'سنحان وبني بهلول', 1),
    ('hamdan', 'sanaa_gov', 'همدان', 2),
    ('bani_matar', 'sanaa_gov', 'بني مطر', 3),
    ('arhab', 'sanaa_gov', 'أرحب', 4),
    ('khormaksar', 'aden', 'خور مكسر', 1),
    ('mansoora', 'aden', 'المنصورة', 2),
    ('sheikh_othman', 'aden', 'الشيخ عثمان', 3),
    ('crater', 'aden', 'صيرة (كريتر)', 4),
    ('qahirah', 'taiz', 'القاهرة', 1),
    ('mudhaffar', 'taiz', 'المظفر', 2),
    ('salah', 'taiz', 'صالة', 3),
    ('dhihar', 'ibb', 'الظهار', 1),
    ('mashannah', 'ibb', 'المشنة', 2),
    ('jiblah', 'ibb', 'جبلة', 3),
    ('mukalla', 'hadhramaut', 'مدينة المكلا', 1),
    ('seiyun', 'hadhramaut', 'سيئون', 2),
    ('tarim', 'hadhramaut', 'تريم', 3)
ON CONFLICT (id) DO UPDATE SET
    governorate_id = EXCLUDED.governorate_id,
    name_ar = EXCLUDED.name_ar,
    sort_order = EXCLUDED.sort_order;

COMMIT;
