CREATE TABLE public.users (
    user_id           BIGINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    full_name         VARCHAR(150) NOT NULL,
    email             VARCHAR(255) NOT NULL UNIQUE CHECK (email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'),
    password_hash     TEXT NOT NULL CHECK (length(password_hash) >= 60),
    google_id         VARCHAR(100) UNIQUE,
    phone             VARCHAR(25) UNIQUE CHECK (phone ~ '^[0-9]+$'),
    avatar_url        TEXT,
    system_role       VARCHAR(20) NOT NULL DEFAULT 'user' CHECK (system_role IN ('user', 'admin', 'moderator', 'guest')),
    account_status    VARCHAR(25) NOT NULL DEFAULT 'pending' CHECK (account_status IN ('active', 'pending', 'suspended', 'disabled')),
    approved_by       BIGINT REFERENCES public.users(user_id),
    approved_at       TIMESTAMPTZ,
    status_reason     TEXT,
    email_verified_at TIMESTAMPTZ,
    terms_accepted_at TIMESTAMPTZ NOT NULL,
    last_login_at     TIMESTAMPTZ,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
