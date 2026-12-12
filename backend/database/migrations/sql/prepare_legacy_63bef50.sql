-- Run against a backup copy of the 63bef50 database before upgrading a populated schema.
CREATE TABLE IF NOT EXISTS public.bunyan_legacy_account_backfill (
    user_id bigint PRIMARY KEY REFERENCES public.users(id),
    terms_accepted_at timestamptz NOT NULL,
    phone varchar(25) CHECK (phone ~ '^\+?[0-9]{7,20}$'),
    system_role varchar(20) CHECK (system_role IN ('owner', 'provider')),
    location_id bigint REFERENCES public.locations(id),
    owner_type varchar(30) CHECK (owner_type IN ('residential', 'commercial', 'industrial', 'renovation', 'infrastructure')),
    identity_number varchar(30),
    provider_type varchar(30) CHECK (provider_type IN ('contractor', 'engineer', 'engineering_office', 'technician', 'supplier')),
    specialization varchar(150),
    license_number varchar(50)
);
