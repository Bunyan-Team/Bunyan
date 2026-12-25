CREATE FUNCTION public.prevent_project_location_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF (
        NEW.governorate_id IS DISTINCT FROM OLD.governorate_id
        OR NEW.directorate_id IS DISTINCT FROM OLD.directorate_id
    ) AND EXISTS (
        SELECT 1
        FROM public.service_requests
        WHERE project_id = OLD.id
          AND status <> 'cancelled'
    ) THEN
        RAISE EXCEPTION 'Project location cannot change while non-cancelled requests exist'
            USING ERRCODE = '55000';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_projects_location_immutable
BEFORE UPDATE OF governorate_id, directorate_id
ON public.projects
FOR EACH ROW
EXECUTE FUNCTION public.prevent_project_location_change();