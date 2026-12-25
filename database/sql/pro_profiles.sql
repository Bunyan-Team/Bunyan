CREATE TABLE public.pro_profiles (
    id SERIAL PRIMARY KEY,

    user_id BIGINT NOT NULL UNIQUE
        REFERENCES public.users(user_id)
        ON DELETE RESTRICT,

    business_name TEXT NOT NULL,

    category_id VARCHAR(30) NOT NULL
        REFERENCES public.categories(id)
        ON DELETE RESTRICT,

    business_phone VARCHAR(25)
        CHECK (business_phone ~ '^\+[1-9][0-9]{1,14}$'),

    headquarters_text TEXT,

    founded_year INTEGER
        CHECK (
            founded_year >= 1900
            AND founded_year <= EXTRACT(YEAR FROM CURRENT_DATE)
        ),

    years_experience INTEGER NOT NULL
        CHECK (years_experience >= 0),

    bio TEXT,

    verification_status TEXT NOT NULL DEFAULT 'draft'
        CHECK (verification_status IN (
            'draft',
            'pending_review',
            'needs_completion',
            'verified'
        )),

    can_submit_bids BOOLEAN NOT NULL DEFAULT FALSE,

    admin_review_note TEXT,

    identity_doc_path TEXT,

    contract_template_path TEXT,

    completed_projects_count INTEGER NOT NULL DEFAULT 0
        CHECK (completed_projects_count >= 0),

    avg_rating NUMERIC(3,2) NOT NULL DEFAULT 0
        CHECK (avg_rating BETWEEN 0 AND 5),

    reviews_count INTEGER NOT NULL DEFAULT 0
        CHECK (reviews_count >= 0),

    verified_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_pro_profiles_directory
ON public.pro_profiles (
    verification_status,
    category_id,
    avg_rating DESC,
    completed_projects_count DESC
);