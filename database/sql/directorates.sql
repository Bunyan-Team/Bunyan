
CREATE TABLE public.directorates (
    id             VARCHAR(50) PRIMARY KEY,

    governorate_id VARCHAR(50) NOT NULL
        REFERENCES public.governorates(id)
        ON DELETE RESTRICT,

    name_ar        VARCHAR(100) NOT NULL,
    sort_order     INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT directorates_id_governorate_unique
        UNIQUE (id, governorate_id)
);
