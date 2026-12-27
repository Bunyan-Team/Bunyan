CREATE FUNCTION public.prevent_contract_history_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Contract history is append-only' USING ERRCODE = '55000';
END;
$$;

CREATE TRIGGER trg_contract_events_append_only
BEFORE UPDATE OR DELETE ON public.contract_events
FOR EACH ROW EXECUTE FUNCTION public.prevent_contract_history_changes();

CREATE TRIGGER trg_contract_signatures_append_only
BEFORE UPDATE OR DELETE ON public.contract_signatures
FOR EACH ROW EXECUTE FUNCTION public.prevent_contract_history_changes();
