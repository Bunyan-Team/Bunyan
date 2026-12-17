CREATE TABLE public.categories (
    id VARCHAR(30) PRIMARY KEY,

    title_ar VARCHAR(150) NOT NULL,

    image_key VARCHAR(100),

    sort_order INTEGER NOT NULL DEFAULT 0
);