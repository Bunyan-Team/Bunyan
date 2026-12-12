CREATE TABLE public.pro_services (
    pro_profile_id INTEGER NOT NULL
        REFERENCES public.pro_profiles(id)
        ON DELETE RESTRICT,

    service_id INTEGER NOT NULL
        REFERENCES public.services(id)
        ON DELETE RESTRICT,

    PRIMARY KEY (pro_profile_id, service_id)
);