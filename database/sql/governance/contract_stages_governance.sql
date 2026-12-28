CREATE FUNCTION public.create_contract_stages()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM public.contract_stages
        WHERE contract_id = NEW.id
    ) THEN
        RETURN NEW;
    END IF;

    INSERT INTO public.contract_stages (
        contract_id,
        sort_order,
        title,
        deliverable_summary
    )
    SELECT
        NEW.id,
        sort_order,
        title,
        deliverable_summary
    FROM public.offer_milestones
    WHERE offer_id = NEW.offer_id
    ORDER BY sort_order;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Offer must contain at least one milestone'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_contracts_create_stages
AFTER UPDATE OF status
ON public.contracts
FOR EACH ROW
WHEN (
    OLD.status IS DISTINCT FROM NEW.status
    AND NEW.status = 'active'
)
EXECUTE FUNCTION public.create_contract_stages();