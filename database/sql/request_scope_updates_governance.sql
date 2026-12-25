CREATE FUNCTION public.prevent_scope_update_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Scope updates cannot be modified or deleted'
        USING ERRCODE = '55000';
END;
$$;

CREATE TRIGGER trg_scope_updates_no_update_delete
BEFORE UPDATE OR DELETE
ON public.request_scope_updates
FOR EACH ROW
EXECUTE FUNCTION public.prevent_scope_update_changes();