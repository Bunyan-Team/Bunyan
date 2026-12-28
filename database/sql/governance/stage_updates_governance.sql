CREATE FUNCTION public.apply_stage_update()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_owner BIGINT;
    v_provider BIGINT;
    v_contract_status TEXT;
    v_stage_status TEXT;
    v_progress SMALLINT;
BEGIN
    SELECT c.owner_id, p.user_id, c.status,
           s.status, s.progress_percent
    INTO v_owner, v_provider, v_contract_status,
         v_stage_status, v_progress
    FROM public.contract_stages s
    JOIN public.contracts c ON c.id = s.contract_id
    JOIN public.pro_profiles p ON p.id = c.pro_profile_id
    WHERE s.id = NEW.contract_stage_id
    FOR UPDATE OF s
    FOR SHARE OF c, p;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Stage does not exist'
            USING ERRCODE = '23503';
    END IF;

    IF v_contract_status <> 'active' THEN
        RAISE EXCEPTION 'Contract must be active'
            USING ERRCODE = '23514';
    END IF;

    IF v_stage_status = 'accepted' THEN
        RAISE EXCEPTION 'Accepted stage cannot be changed'
            USING ERRCODE = '23514';
    END IF;

    CASE NEW.update_type

        WHEN 'progress' THEN

            IF NEW.author_user_id <> v_provider THEN
                RAISE EXCEPTION 'Only the provider can update progress'
                    USING ERRCODE = '23514';
            END IF;

            IF v_stage_status = 'awaiting_handover' THEN
                RAISE EXCEPTION 'Stage is awaiting owner decision'
                    USING ERRCODE = '23514';
            END IF;

            UPDATE public.contract_stages
            SET progress_percent = NEW.progress_percent_snapshot,
                status = CASE
                    WHEN NEW.progress_percent_snapshot = 100
                    THEN 'awaiting_handover'
                    ELSE 'in_progress'
                END,
                updated_at = CURRENT_TIMESTAMP
            WHERE id = NEW.contract_stage_id;

        WHEN 'handover_accept' THEN

            IF NEW.author_user_id <> v_owner
                OR v_stage_status <> 'awaiting_handover'
                OR v_progress <> 100
                OR NEW.progress_percent_snapshot <> v_progress
            THEN
                RAISE EXCEPTION 'Invalid handover acceptance'
                    USING ERRCODE = '23514';
            END IF;

            UPDATE public.contract_stages
            SET status = 'accepted',
                accepted_at = CURRENT_TIMESTAMP,
                updated_at = CURRENT_TIMESTAMP
            WHERE id = NEW.contract_stage_id;

        WHEN 'correction_request' THEN

            IF NEW.author_user_id <> v_owner
                OR v_stage_status <> 'awaiting_handover'
                OR NEW.progress_percent_snapshot <> v_progress
                OR NEW.notes IS NULL
                OR length(trim(NEW.notes)) = 0
            THEN
                RAISE EXCEPTION 'Invalid correction request'
                    USING ERRCODE = '23514';
            END IF;

            UPDATE public.contract_stages
            SET status = 'correction_requested',
                updated_at = CURRENT_TIMESTAMP
            WHERE id = NEW.contract_stage_id;

    END CASE;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_stage_updates_apply
AFTER INSERT ON public.stage_updates
FOR EACH ROW
EXECUTE FUNCTION public.apply_stage_update();