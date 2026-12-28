CREATE FUNCTION public.check_dispute()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_owner BIGINT;
    v_provider BIGINT;
    v_contract_status TEXT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION 'Disputes cannot be deleted'
            USING ERRCODE = '55000';
    END IF;

    SELECT c.owner_id, p.user_id, c.status
    INTO v_owner, v_provider, v_contract_status
    FROM public.contracts c
    JOIN public.pro_profiles p
        ON p.id = c.pro_profile_id
    WHERE c.id = NEW.contract_id
    FOR UPDATE OF c;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Contract does not exist'
            USING ERRCODE = '23503';
    END IF;

    IF NEW.opened_by_user_id NOT IN (v_owner, v_provider) THEN
        RAISE EXCEPTION 'Dispute must be opened by a contract party'
            USING ERRCODE = '23514';
    END IF;

    IF TG_OP = 'INSERT' THEN

        IF v_contract_status NOT IN ('active', 'disputed') THEN
            RAISE EXCEPTION 'Contract is not eligible for dispute'
                USING ERRCODE = '23514';
        END IF;

        IF NEW.status <> 'open' THEN
            RAISE EXCEPTION 'New dispute must be open'
                USING ERRCODE = '23514';
        END IF;

        UPDATE public.contracts
        SET status = 'disputed',
            updated_at = CURRENT_TIMESTAMP
        WHERE id = NEW.contract_id;

    ELSE

        IF NEW IS NOT DISTINCT FROM OLD THEN
            RETURN NEW;
        END IF;

        IF OLD.status = 'resolved' THEN
            RAISE EXCEPTION 'Resolved dispute cannot be modified'
                USING ERRCODE = '55000';
        END IF;

        IF (
            NEW.id,
            NEW.contract_id,
            NEW.opened_by_user_id,
            NEW.reason,
            NEW.created_at
        ) IS DISTINCT FROM (
            OLD.id,
            OLD.contract_id,
            OLD.opened_by_user_id,
            OLD.reason,
            OLD.created_at
        ) THEN
            RAISE EXCEPTION 'Original dispute cannot be modified'
                USING ERRCODE = '55000';
        END IF;

    END IF;

    IF NEW.status = 'resolved' THEN

        IF NOT EXISTS (
            SELECT 1
            FROM public.users
            WHERE user_id = NEW.resolved_by_admin_id
              AND system_role = 'admin'
              AND account_status = 'active'
        ) THEN
            RAISE EXCEPTION 'Dispute requires an active admin'
                USING ERRCODE = '23514';
        END IF;

        NEW.resolved_at := CURRENT_TIMESTAMP;

    ELSE

        IF NEW.resolved_by_admin_id IS NOT NULL
            OR NEW.resolved_at IS NOT NULL
            OR NEW.admin_resolution_note IS NOT NULL THEN
            RAISE EXCEPTION 'Dispute has not been resolved yet'
                USING ERRCODE = '23514';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_disputes_check
BEFORE INSERT OR UPDATE OR DELETE
ON public.disputes
FOR EACH ROW
EXECUTE FUNCTION public.check_dispute();