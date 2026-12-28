CREATE FUNCTION public.check_message_sender()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.conversation_id IS DISTINCT FROM OLD.conversation_id
           OR NEW.sender_user_id IS DISTINCT FROM OLD.sender_user_id THEN
            RAISE EXCEPTION 'Message sender and conversation cannot be changed'
                USING ERRCODE = '55000';
        END IF;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.conversations c
        JOIN public.pro_profiles p
            ON p.id = c.pro_profile_id
        WHERE c.id = NEW.conversation_id
          AND (
              NEW.sender_user_id = c.owner_id
              OR NEW.sender_user_id = p.user_id
          )
    ) THEN
        RAISE EXCEPTION 'Message sender must be a conversation participant'
            USING ERRCODE = '23514';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_messages_check_sender
BEFORE INSERT OR UPDATE OF conversation_id, sender_user_id
ON public.messages
FOR EACH ROW
EXECUTE FUNCTION public.check_message_sender();