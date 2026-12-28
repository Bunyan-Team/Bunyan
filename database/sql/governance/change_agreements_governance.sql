CREATE FUNCTION public.check_change_agreement()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_owner BIGINT;
    v_provider BIGINT;
    v_contract_status TEXT;
BEGIN
    SELECT c.owner_id, p.user_id, c.status
    INTO v_owner, v_provider, v_contract_status
    FROM public.contracts c
    JOIN public.pro_profiles p
        ON p.id = c.pro_profile_id
    WHERE c.id = NEW.contract_id
    FOR SHARE OF c, p;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Contract does not exist'
            USING ERRCODE = '23503';
    END IF;

    IF NEW.requested_by_user_id NOT IN (v_owner, v_provider) THEN
        RAISE EXCEPTION 'Requester must be a contract party'
            USING ERRCODE = '23514';
    END IF;

    IF TG_OP = 'UPDATE' THEN

        IF NEW IS NOT DISTINCT FROM OLD THEN
            RETURN NEW;
        END IF;

        IF OLD.status <> 'pending_counterparty' THEN
            RAISE EXCEPTION 'Finalized agreement cannot be modified'
                USING ERRCODE = '55000';
        END IF;

        IF (
            NEW.contract_id,
            NEW.sequence_number,
            NEW.requested_by_user_id,
            NEW.reason,
            NEW.scope_delta_text,
            NEW.price_delta,
            NEW.duration_delta_days,
            NEW.created_at
        ) IS DISTINCT FROM (
            OLD.contract_id,
            OLD.sequence_number,
            OLD.requested_by_user_id,
            OLD.reason,
            OLD.scope_delta_text,
            OLD.price_delta,
            OLD.duration_delta_days,
            OLD.created_at
        ) THEN
            RAISE EXCEPTION 'Agreement terms cannot be modified'
                USING ERRCODE = '55000';
        END IF;

    END IF;

    IF v_contract_status <> 'active' THEN
        RAISE EXCEPTION 'Contract must be active'
            USING ERRCODE = '23514';
    END IF;

    IF TG_OP = 'INSERT' THEN

        IF NEW.status <> 'pending_counterparty' THEN
            RAISE EXCEPTION 'New agreement must be pending'
                USING ERRCODE = '23514';
        END IF;

        IF NEW.requested_by_user_id = v_owner THEN
            NEW.owner_approved_at := CURRENT_TIMESTAMP;
            NEW.pro_approved_at := NULL;
        ELSE
            NEW.pro_approved_at := CURRENT_TIMESTAMP;
            NEW.owner_approved_at := NULL;
        END IF;

    ELSE

        NEW.owner_approved_at := OLD.owner_approved_at;
        NEW.pro_approved_at := OLD.pro_approved_at;

        IF NEW.status = 'approved' THEN
            IF OLD.requested_by_user_id = v_owner THEN
                NEW.pro_approved_at := CURRENT_TIMESTAMP;
            ELSE
                NEW.owner_approved_at := CURRENT_TIMESTAMP;
            END IF;
        END IF;

    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_change_agreements_check
BEFORE INSERT OR UPDATE ON public.change_agreements
FOR EACH ROW
EXECUTE FUNCTION public.check_change_agreement();