CREATE FUNCTION public.check_pro_profile_owner()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.user_id IS DISTINCT FROM OLD.user_id THEN
            RAISE EXCEPTION 'Professional profile ownership cannot be changed'
                USING ERRCODE = '55000';
        END IF;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.users
        WHERE user_id = NEW.user_id
          AND system_role = 'provider'
    ) THEN
        RAISE EXCEPTION 'Only providers can own professional profiles'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_pro_profiles_check_owner
BEFORE INSERT OR UPDATE OF user_id
ON public.pro_profiles
FOR EACH ROW
EXECUTE FUNCTION public.check_pro_profile_owner();