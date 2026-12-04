CREATE TABLE public.owners (
    owner_id SERIAL PRIMARY KEY,
    user_id bigint NOT NULL UNIQUE REFERENCES public.users (id),
    address text,
    location_id integer REFERENCES public.locations (location_id)
);
