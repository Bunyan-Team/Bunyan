CREATE FUNCTION public.prevent_user_role_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.system_role IS DISTINCT FROM OLD.system_role THEN
        RAISE EXCEPTION 'User system role cannot be changed'
            USING ERRCODE = '55000';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_users_role_immutable
BEFORE UPDATE OF system_role
ON public.users
FOR EACH ROW
EXECUTE FUNCTION public.prevent_user_role_change();