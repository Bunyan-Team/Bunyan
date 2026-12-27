CREATE FUNCTION public.check_contract_offer()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF (NEW.offer_id, NEW.service_request_id, NEW.project_id, NEW.owner_id, NEW.pro_profile_id)
           IS DISTINCT FROM
           (OLD.offer_id, OLD.service_request_id, OLD.project_id, OLD.owner_id, OLD.pro_profile_id) THEN
            RAISE EXCEPTION 'Contract parties and source cannot change' USING ERRCODE = '55000';
        END IF;
    ELSE
        PERFORM 1 FROM public.offers o
        JOIN public.service_requests r ON r.id = o.service_request_id
        WHERE o.id = NEW.offer_id AND o.status = 'accepted'
          AND o.scope_version_at_submit = r.scope_version
        FOR SHARE OF o, r;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Contract requires a current accepted offer' USING ERRCODE = '23514';
        END IF;
    END IF;

    IF NEW.status = 'active' AND (
        SELECT count(*) FROM public.contract_signatures
        WHERE contract_id = NEW.id AND agreed_terms
    ) <> 2 THEN
        RAISE EXCEPTION 'Both signatures are required for activation' USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_contracts_check_offer
BEFORE INSERT OR UPDATE ON public.contracts
FOR EACH ROW EXECUTE FUNCTION public.check_contract_offer();

CREATE FUNCTION public.check_contract_signer()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    PERFORM 1 FROM public.contracts c
    JOIN public.pro_profiles p ON p.id = c.pro_profile_id
    WHERE c.id = NEW.contract_id
      AND ((NEW.signer_role = 'owner' AND NEW.signer_user_id = c.owner_id)
        OR (NEW.signer_role = 'pro' AND NEW.signer_user_id = p.user_id))
    FOR SHARE OF c, p;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Signer does not match the contract party' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_contract_signatures_check_party
BEFORE INSERT ON public.contract_signatures
FOR EACH ROW EXECUTE FUNCTION public.check_contract_signer();
