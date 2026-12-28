CREATE OR REPLACE FUNCTION public.prevent_scope_update_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Scope updates cannot be modified or deleted'
        USING ERRCODE = '55000';
END;
$$;

DROP TRIGGER IF EXISTS trg_scope_updates_no_update_delete
ON public.request_scope_updates;

CREATE TRIGGER trg_scope_updates_no_update_delete
BEFORE UPDATE OR DELETE
ON public.request_scope_updates
FOR EACH ROW
EXECUTE FUNCTION public.prevent_scope_update_changes();


CREATE OR REPLACE FUNCTION public.check_scope_update_source()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.source_message_id IS NOT NULL THEN
        IF NOT EXISTS (
            SELECT 1
            FROM public.messages m
            JOIN public.conversations c
                ON c.id = m.conversation_id
            WHERE m.id = NEW.source_message_id
              AND c.service_request_id = NEW.service_request_id
        ) THEN
            RAISE EXCEPTION 'Source message must belong to the same service request'
                USING ERRCODE = '23514';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_scope_updates_check_source
ON public.request_scope_updates;

CREATE TRIGGER trg_scope_updates_check_source
BEFORE INSERT
ON public.request_scope_updates
FOR EACH ROW
EXECUTE FUNCTION public.check_scope_update_source();