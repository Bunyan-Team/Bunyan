CREATE FUNCTION public.check_project_owner()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.users
        WHERE user_id = NEW.owner_id
          AND system_role = 'owner'
    ) THEN
        RAISE EXCEPTION 'Project owner must have owner role'
            USING ERRCODE = '23514';
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF NEW.owner_id IS DISTINCT FROM OLD.owner_id
           AND EXISTS (
               SELECT 1
               FROM public.service_requests
               WHERE project_id = OLD.id
           )
        THEN
            RAISE EXCEPTION 'Cannot change owner of a project with service requests'
                USING ERRCODE = '55000';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_projects_check_owner
BEFORE INSERT OR UPDATE OF owner_id
ON public.projects
FOR EACH ROW
EXECUTE FUNCTION public.check_project_owner();