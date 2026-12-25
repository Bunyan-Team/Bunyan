CREATE FUNCTION public.prevent_admin_records_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Admin records are append-only'
        USING ERRCODE = '55000';
END;
$$;

CREATE TRIGGER trg_admin_records_no_update_delete
BEFORE UPDATE OR DELETE
ON public.admin_records
FOR EACH ROW
EXECUTE FUNCTION public.prevent_admin_records_changes();

CREATE TRIGGER trg_admin_records_no_truncate
BEFORE TRUNCATE
ON public.admin_records
FOR EACH STATEMENT
EXECUTE FUNCTION public.prevent_admin_records_changes();