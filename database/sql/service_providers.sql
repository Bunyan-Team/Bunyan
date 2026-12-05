CREATE TABLE public.service_providers (
    provider_id SERIAL PRIMARY KEY,
    user_id bigint NOT NULL UNIQUE REFERENCES public.users (id),
    provider_type text,
    specialization text,
    experience_years integer CHECK (experience_years >= 0),
    location_id integer REFERENCES public.locations (location_id),
    description text,
    verification_status text,
    average_rating numeric(3,2),
    availability_status text,
    contract_template_file text
);