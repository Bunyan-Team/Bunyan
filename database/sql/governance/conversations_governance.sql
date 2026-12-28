CREATE FUNCTION public.check_conversation_owner()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.service_request_id IS DISTINCT FROM OLD.service_request_id
           OR NEW.owner_id IS DISTINCT FROM OLD.owner_id
           OR NEW.pro_profile_id IS DISTINCT FROM OLD.pro_profile_id THEN
            RAISE EXCEPTION 'Conversation participants cannot be changed'
                USING ERRCODE = '55000';
        END IF;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.service_requests
        WHERE id = NEW.service_request_id
          AND owner_id = NEW.owner_id
    ) THEN
        RAISE EXCEPTION 'Conversation owner must be the service request owner'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_conversations_check_owner
BEFORE INSERT OR UPDATE OF service_request_id, owner_id, pro_profile_id
ON public.conversations
FOR EACH ROW
EXECUTE FUNCTION public.check_conversation_owner();