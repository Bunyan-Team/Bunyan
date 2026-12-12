
CREATE TABLE public.categories (
    id VARCHAR(30) PRIMARY KEY,
    title_ar VARCHAR(150) NOT NULL,
    image_key VARCHAR(100),
    sort_order INTEGER NOT NULL DEFAULT 0
);

INSERT INTO public.categories
    (id, title_ar, image_key, sort_order)
VALUES
    ('engineering', 'هندسة ومكاتب هندسية', 'engineering', 1),
    ('contracting', 'مقاولات وشركات', 'contracting', 2),
    ('craftsmen', 'حرفيون', 'craftsmen', 3),
    ('materials', 'توريد مواد', 'materials', 4);
