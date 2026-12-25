CREATE TABLE public.users (
    user_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    full_name VARCHAR(150) NOT NULL,

    email VARCHAR(255) NOT NULL,

    password_hash TEXT,

    google_id VARCHAR(100) UNIQUE,

    phone VARCHAR(25)
        CHECK (phone ~ '^\+[1-9][0-9]{1,14}$'),

    system_role VARCHAR(20) NOT NULL
        CHECK (system_role IN (
            'admin',
            'owner',
            'provider'
        )),

    account_status VARCHAR(25) NOT NULL
        CHECK (account_status IN (
            'active',
            'pending_approval',
            'suspended',
            'rejected'
        )),

    approved_by BIGINT
        REFERENCES public.users(user_id)
        ON DELETE RESTRICT,

    status_reason TEXT,

    email_verified_at TIMESTAMPTZ,

    terms_accepted_at TIMESTAMPTZ NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_users_auth_method
        CHECK (
            (password_hash IS NOT NULL AND length(trim(password_hash)) > 0)
            OR
            (google_id IS NOT NULL AND length(trim(google_id)) > 0)
        )
);

CREATE UNIQUE INDEX idx_users_email_lower
ON public.users (LOWER(email));