
CREATE TABLE public.governorates (
    id         VARCHAR(50) PRIMARY KEY,
    name_ar    VARCHAR(100) NOT NULL,
    sort_order INTEGER NOT NULL DEFAULT 0
);
