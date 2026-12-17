INSERT INTO public.governorates (id, name_ar, sort_order)
VALUES
    ('amanat_alasimah', 'أمانة العاصمة', 1),
    ('sanaa_gov', 'صنعاء', 2),
    ('aden', 'عدن', 3),
    ('taiz', 'تعز', 4),
    ('ibb', 'إب', 5),
    ('hadhramaut', 'حضرموت', 6)
ON CONFLICT (id) DO UPDATE SET
    name_ar = EXCLUDED.name_ar,
    sort_order = EXCLUDED.sort_order;