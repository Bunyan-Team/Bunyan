CREATE FUNCTION public.check_review()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_owner BIGINT;
    v_profile INTEGER;
    v_status TEXT;
    v_closed_at TIMESTAMPTZ;
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION 'Reviews cannot be deleted'
            USING ERRCODE = '55000';
    END IF;

    IF TG_OP = 'UPDATE' THEN

        IF NEW IS NOT DISTINCT FROM OLD THEN
            RETURN NEW;
        END IF;

        IF (
            NEW.id,
            NEW.contract_id,
            NEW.reviewer_user_id,
            NEW.pro_profile_id,
            NEW.rating,
            NEW.comment,
            NEW.created_at
        ) IS DISTINCT FROM (
            OLD.id,
            OLD.contract_id,
            OLD.reviewer_user_id,
            OLD.pro_profile_id,
            OLD.rating,
            OLD.comment,
            OLD.created_at
        ) THEN
            RAISE EXCEPTION 'Original review cannot be modified'
                USING ERRCODE = '55000';
        END IF;

        IF OLD.pro_reply IS NOT NULL
            OR OLD.pro_replied_at IS NOT NULL THEN
            RAISE EXCEPTION 'Provider reply cannot be modified'
                USING ERRCODE = '55000';
        END IF;

        IF NEW.pro_reply IS NULL
            OR length(trim(NEW.pro_reply)) = 0 THEN
            RAISE EXCEPTION 'Provider reply cannot be empty'
                USING ERRCODE = '23514';
        END IF;

        NEW.pro_replied_at := CURRENT_TIMESTAMP;

        RETURN NEW;

    END IF;

    SELECT owner_id, pro_profile_id, status, closed_at
    INTO v_owner, v_profile, v_status, v_closed_at
    FROM public.contracts
    WHERE id = NEW.contract_id
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Contract does not exist'
            USING ERRCODE = '23503';
    END IF;

    IF NEW.reviewer_user_id <> v_owner
        OR NEW.pro_profile_id <> v_profile THEN
        RAISE EXCEPTION 'Review does not match contract parties'
            USING ERRCODE = '23514';
    END IF;

    IF v_status <> 'completed' OR v_closed_at IS NULL THEN
        RAISE EXCEPTION 'Contract must be completed and closed'
            USING ERRCODE = '23514';
    END IF;

    IF NEW.pro_reply IS NOT NULL
        OR NEW.pro_replied_at IS NOT NULL THEN
        RAISE EXCEPTION 'Review must be created without a reply'
            USING ERRCODE = '23514';
    END IF;

    PERFORM 1
    FROM public.pro_profiles
    WHERE id = NEW.pro_profile_id
    FOR NO KEY UPDATE;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_reviews_check
BEFORE INSERT OR UPDATE OR DELETE
ON public.reviews
FOR EACH ROW
EXECUTE FUNCTION public.check_review();


CREATE FUNCTION public.update_provider_rating()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE public.pro_profiles
    SET avg_rating = (
            SELECT COALESCE(ROUND(AVG(rating), 2), 0)
            FROM public.reviews
            WHERE pro_profile_id = NEW.pro_profile_id
        ),
        reviews_count = (
            SELECT COUNT(*)
            FROM public.reviews
            WHERE pro_profile_id = NEW.pro_profile_id
        ),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = NEW.pro_profile_id;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_reviews_update_rating
AFTER INSERT ON public.reviews
FOR EACH ROW
EXECUTE FUNCTION public.update_provider_rating();