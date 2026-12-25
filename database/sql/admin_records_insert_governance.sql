CREATE FUNCTION public.check_active_admin()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.users
        WHERE user_id = NEW.admin_user_id
          AND system_role = 'admin'
          AND account_status = 'active'
    ) THEN
        RAISE EXCEPTION 'An active admin is required'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_admin_records_check_admin
BEFORE INSERT
ON public.admin_records
FOR EACH ROW
EXECUTE FUNCTION public.check_active_admin();