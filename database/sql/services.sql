CREATE TABLE public.services (
    id SERIAL PRIMARY KEY,

    category_id VARCHAR(30) NOT NULL
        REFERENCES public.categories(id)
        ON DELETE RESTRICT,

    title_ar VARCHAR(200) NOT NULL,

    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT services_category_title_unique
        UNIQUE (category_id, title_ar),

    CONSTRAINT services_id_category_unique
        UNIQUE (id, category_id)
);