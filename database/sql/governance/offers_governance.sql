CREATE FUNCTION public.check_offer_submission()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    request_row public.service_requests%ROWTYPE;
BEGIN
    IF TG_OP = 'UPDATE' AND OLD.status = 'accepted' THEN
        IF NEW IS DISTINCT FROM OLD THEN
            RAISE EXCEPTION 'Accepted offer cannot be changed' USING ERRCODE = '55000';
        END IF;
        RETURN NEW;
    END IF;

    IF NEW.status NOT IN ('sent', 'accepted') THEN
        RETURN NEW;
    END IF;

    SELECT * INTO request_row
    FROM public.service_requests
    WHERE id = NEW.service_request_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Service request does not exist' USING ERRCODE = '23503';
    END IF;

    IF NEW.scope_version_at_submit <> request_row.scope_version THEN
        RAISE EXCEPTION 'Offer scope version is outdated' USING ERRCODE = '23514';
    END IF;

    IF request_row.visibility = 'direct'
       AND NEW.pro_profile_id IS DISTINCT FROM request_row.target_pro_id THEN
        RAISE EXCEPTION 'Offer does not match the direct request' USING ERRCODE = '23514';
    END IF;

    PERFORM 1 FROM public.pro_profiles p
    JOIN public.users u ON u.user_id = p.user_id
    WHERE p.id = NEW.pro_profile_id
      AND u.system_role = 'provider'
      AND u.account_status = 'active'
      AND p.verification_status = 'verified'
      AND p.can_submit_bids
    FOR SHARE OF p, u;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Provider is not eligible to bid' USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_offers_check_submission
BEFORE INSERT OR UPDATE ON public.offers
FOR EACH ROW EXECUTE FUNCTION public.check_offer_submission();

CREATE FUNCTION public.reconfirm_offers_on_scope_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE public.offers
    SET status = 'needs_reconfirmation', updated_at = CURRENT_TIMESTAMP
    WHERE service_request_id = NEW.id AND status = 'sent';
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_requests_reconfirm_offers
AFTER UPDATE OF scope_version ON public.service_requests
FOR EACH ROW WHEN (NEW.scope_version > OLD.scope_version)
EXECUTE FUNCTION public.reconfirm_offers_on_scope_change();
