CREATE FUNCTION public.check_admin_record_target()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    target_table TEXT;
    target_key TEXT;
    target_exists BOOLEAN;
BEGIN
    CASE NEW.target_type
        WHEN 'user' THEN
            target_table := 'users';
            target_key := 'user_id';
        WHEN 'pro_profile' THEN
            target_table := 'pro_profiles';
            target_key := 'id';
        WHEN 'project' THEN
            target_table := 'projects';
            target_key := 'id';
        WHEN 'contract' THEN
            target_table := 'contracts';
            target_key := 'id';
        WHEN 'dispute' THEN
            target_table := 'disputes';
            target_key := 'id';
        ELSE
            RAISE EXCEPTION 'Unsupported admin record target type'
                USING ERRCODE = '23514';
    END CASE;

    IF to_regclass(format('public.%I', target_table)) IS NULL THEN
        RAISE EXCEPTION 'Target table public.% does not exist yet', target_table
            USING ERRCODE = '55000';
    END IF;

    EXECUTE format(
        'SELECT EXISTS (SELECT 1 FROM public.%I WHERE %I = $1)',
        target_table,
        target_key
    )
    INTO target_exists
    USING NEW.target_id;

    IF NOT target_exists THEN
        RAISE EXCEPTION 'Admin record target does not exist'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_admin_records_check_target
BEFORE INSERT
ON public.admin_records
FOR EACH ROW
EXECUTE FUNCTION public.check_admin_record_target();