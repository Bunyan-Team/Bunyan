
CREATE TABLE public.pro_profiles (
    id SERIAL PRIMARY KEY,

    user_id BIGINT NOT NULL UNIQUE
        REFERENCES public.users(id),

    provider_type TEXT,
    specialization TEXT,

    years_experience INTEGER NOT NULL
        CHECK (years_experience >= 0),

    location_id INTEGER
        REFERENCES public.locations(location_id),

    bio TEXT,

    verification_status TEXT NOT NULL DEFAULT 'draft'
        CHECK (
            verification_status IN (
                'draft',
                'pending_review',
                'needs_completion',
                'verified'
            )
        ),

    avg_rating NUMERIC(3,2)
        CHECK (avg_rating BETWEEN 1 AND 5),

    availability_status TEXT,
    contract_template_path TEXT,

    business_name TEXT NOT NULL,

    category_id VARCHAR(30) NOT NULL
        REFERENCES public.categories(id)
        ON DELETE RESTRICT,

    business_phone VARCHAR(25),
    headquarters_text TEXT,
    founded_year INTEGER,
    admin_review_note TEXT,
    identity_doc_path TEXT,

    completed_projects_count INTEGER NOT NULL DEFAULT 0
        CHECK (completed_projects_count >= 0),

    reviews_count INTEGER NOT NULL DEFAULT 0
        CHECK (reviews_count >= 0),

    verified_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
