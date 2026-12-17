INSERT INTO public.categories
    (id, title_ar, image_key, sort_order)
VALUES
    ('engineering', 'هندسة ومكاتب هندسية', 'engineering', 1),
    ('contracting', 'مقاولات وشركات', 'contracting', 2),
    ('craftsmen', 'حرفيون', 'craftsmen', 3),
    ('materials', 'توريد مواد', 'materials', 4)

ON CONFLICT (id) DO UPDATE SET
    title_ar = EXCLUDED.title_ar,
    image_key = EXCLUDED.image_key,
    sort_order = EXCLUDED.sort_order;