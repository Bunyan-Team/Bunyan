-- Preserve legacy identifiers so foreign keys and existing clients keep the same references.
CREATE TEMP TABLE bunyan_upgrade_accounts ON COMMIT DROP AS
SELECT u.id, trim(u.name) AS full_name, lower(trim(u.email)) AS email,
    u.password AS password_hash, u.google_id,
    COALESCE(b.phone, u.phone) AS phone,
    CASE WHEN u.role <> 'user' THEN u.role
        WHEN o.id IS NOT NULL THEN 'owner'
        WHEN p.id IS NOT NULL THEN 'provider'
        ELSE b.system_role
    END AS system_role,
    u.account_status, u.suspended_reason AS status_reason,
    u.email_verified_at, b.terms_accepted_at, u.created_at, u.updated_at
FROM bunyan_legacy_63bef50.users u
LEFT JOIN bunyan_legacy_63bef50.owners o ON o.user_id = u.id
LEFT JOIN bunyan_legacy_63bef50.service_providers p ON p.user_id = u.id
LEFT JOIN bunyan_legacy_63bef50.bunyan_legacy_account_backfill b ON b.user_id = u.id;

DO $validate$
BEGIN
    IF EXISTS (
        SELECT 1 FROM bunyan_upgrade_accounts
        WHERE phone IS NULL OR phone !~ '^\+?[0-9]{7,20}$'
           OR terms_accepted_at IS NULL
           OR system_role IS NULL OR system_role NOT IN ('admin', 'owner', 'provider')
           OR (account_status = 'suspended' AND length(trim(coalesce(status_reason, ''))) < 5)
    ) THEN
        RAISE EXCEPTION 'Legacy account data is incomplete or incompatible; prepare verified backfill values before migrating.'
            USING HINT = 'See backend/POSTGRESQL_GOVERNANCE_UPGRADE.md.';
    END IF;

    IF EXISTS (SELECT lower(email) FROM bunyan_upgrade_accounts GROUP BY lower(email) HAVING count(*) > 1)
       OR EXISTS (SELECT phone FROM bunyan_upgrade_accounts GROUP BY phone HAVING count(*) > 1) THEN
        RAISE EXCEPTION 'Resolve duplicate legacy emails or phone numbers before migrating.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM bunyan_legacy_63bef50.owners o
        JOIN bunyan_upgrade_accounts u ON u.id = o.user_id
        LEFT JOIN bunyan_legacy_63bef50.bunyan_legacy_account_backfill b ON b.user_id = o.user_id
        WHERE u.system_role <> 'owner' OR coalesce(b.location_id, o.location_id) IS NULL
           OR b.owner_type IS NULL OR nullif(trim(b.identity_number), '') IS NULL
    ) OR EXISTS (
        SELECT 1 FROM bunyan_legacy_63bef50.service_providers p
        JOIN bunyan_upgrade_accounts u ON u.id = p.user_id
        LEFT JOIN bunyan_legacy_63bef50.bunyan_legacy_account_backfill b ON b.user_id = p.user_id
        WHERE u.system_role <> 'provider' OR coalesce(b.location_id, p.location_id) IS NULL
           OR b.provider_type IS NULL OR nullif(trim(b.license_number), '') IS NULL
           OR nullif(trim(coalesce(b.specialization, p.specialization)), '') IS NULL
    ) THEN
        RAISE EXCEPTION 'Legacy profiles need verified location, role, identity or licence data before migrating.'
            USING HINT = 'Resolve users with both an owner and a provider profile before upgrading.';
    END IF;
END
$validate$;

INSERT INTO public.locations (location_id, country, city, area, latitude, longitude)
SELECT id, country, city, area, latitude, longitude FROM bunyan_legacy_63bef50.locations;

INSERT INTO public.users (
    user_id, full_name, email, password_hash, google_id, phone, system_role, account_status,
    status_reason, email_verified_at, terms_accepted_at, created_at, updated_at
)
SELECT id, full_name, email, password_hash, google_id, phone, system_role, account_status,
    status_reason, email_verified_at AT TIME ZONE 'UTC', terms_accepted_at,
    coalesce(created_at AT TIME ZONE 'UTC', CURRENT_TIMESTAMP),
    coalesce(updated_at AT TIME ZONE 'UTC', created_at AT TIME ZONE 'UTC', CURRENT_TIMESTAMP)
FROM bunyan_upgrade_accounts;

INSERT INTO public.owners (
    owner_id, user_id, location_id, owner_type, identity_number, can_publish_projects, created_at, updated_at
)
SELECT o.id, o.user_id, coalesce(b.location_id, o.location_id), b.owner_type, trim(b.identity_number),
    u.account_status = 'active',
    coalesce(o.created_at AT TIME ZONE 'UTC', CURRENT_TIMESTAMP),
    coalesce(o.updated_at AT TIME ZONE 'UTC', o.created_at AT TIME ZONE 'UTC', CURRENT_TIMESTAMP)
FROM bunyan_legacy_63bef50.owners o
JOIN bunyan_upgrade_accounts u ON u.id = o.user_id
JOIN bunyan_legacy_63bef50.bunyan_legacy_account_backfill b ON b.user_id = o.user_id;

INSERT INTO public.service_providers (
    provider_id, user_id, location_id, provider_type, specialization, license_number,
    experience_years, description, contract_template_file, availability_status, can_submit_bids,
    average_rating, total_reviews, created_at, updated_at
)
SELECT p.id, p.user_id, coalesce(b.location_id, p.location_id), b.provider_type,
    trim(coalesce(b.specialization, p.specialization)), trim(b.license_number),
    p.experience_years, p.description, p.contract_template_file,
    CASE WHEN u.account_status = 'active' THEN p.availability_status ELSE 'unavailable' END,
    u.account_status = 'active', coalesce(p.average_rating, 0), p.reviews_count,
    coalesce(p.created_at AT TIME ZONE 'UTC', CURRENT_TIMESTAMP),
    coalesce(p.updated_at AT TIME ZONE 'UTC', p.created_at AT TIME ZONE 'UTC', CURRENT_TIMESTAMP)
FROM bunyan_legacy_63bef50.service_providers p
JOIN bunyan_upgrade_accounts u ON u.id = p.user_id
JOIN bunyan_legacy_63bef50.bunyan_legacy_account_backfill b ON b.user_id = p.user_id;

INSERT INTO public.construction_projects (project_id, owner_id, location_id, name, description, status, created_at, updated_at)
SELECT id, owner_id, location_id, name, description, status, created_at AT TIME ZONE 'UTC', updated_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.construction_projects;

INSERT INTO public.service_requests (
    request_id, project_id, target_provider_id, visibility, category_code, service_type,
    description, quick_specs, scope_version, status, created_at, updated_at
)
SELECT id, project_id, target_provider_id, visibility, category_code, service_type,
    description, quick_specs, scope_version, status, created_at AT TIME ZONE 'UTC', updated_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.service_requests;

INSERT INTO public.project_files (file_id, project_id, request_id, file_name, file_url, uploaded_at)
SELECT id, project_id, request_id, file_name, file_url, uploaded_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.project_files;

INSERT INTO public.service_offers (
    offer_id, request_id, provider_id, scope_version_at_submit, price, pricing_type, currency,
    unit, quantity, duration, description, exclusions, milestones_json, status, created_at, updated_at
)
SELECT id, request_id, provider_id, scope_version_at_submit, price, pricing_type, currency,
    unit, quantity, duration, description, exclusions, milestones_json, status, created_at AT TIME ZONE 'UTC', updated_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.service_offers;

INSERT INTO public.contracts (
    contract_id, offer_id, contract_number, status, start_date, end_date, owner_approved,
    provider_approved, owner_signature, provider_signature, owner_signed_at, provider_signed_at,
    contract_file, document_sha256, created_at, updated_at
)
SELECT id, offer_id, contract_number, status, start_date, end_date, owner_approved,
    provider_approved, owner_signature, provider_signature, owner_signed_at AT TIME ZONE 'UTC', provider_signed_at AT TIME ZONE 'UTC',
    contract_file, document_sha256, created_at AT TIME ZONE 'UTC', updated_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.contracts;

INSERT INTO public.project_stages (stage_id, contract_id, name, status, progress, sequence_no, correction_notes, accepted_at, created_at, updated_at)
SELECT id, contract_id, name, status, progress, sequence_no, correction_notes,
    accepted_at AT TIME ZONE 'UTC', created_at AT TIME ZONE 'UTC', updated_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.project_stages;

INSERT INTO public.stage_updates (update_id, stage_id, provider_id, progress, report, file_url, created_at)
SELECT id, stage_id, provider_id, progress, report, file_url, created_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.stage_updates;

INSERT INTO public.conversations (conversation_id, owner_id, provider_id, context_type, project_id, request_id, contract_id, created_at)
SELECT id, owner_id, provider_id, context_type, project_id, request_id, contract_id, created_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.conversations;

INSERT INTO public.messages (message_id, conversation_id, sender_user_id, content, sent_at)
SELECT id, conversation_id, sender_user_id, content, sent_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.messages;

INSERT INTO public.message_attachments (attachment_id, message_id, file_name, file_url, uploaded_at)
SELECT id, message_id, file_name, file_url, uploaded_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.message_attachments;

INSERT INTO public.reviews (review_id, contract_id, owner_id, provider_id, rating, comment, pro_reply, created_at)
SELECT id, contract_id, owner_id, provider_id, rating, comment, pro_reply, created_at AT TIME ZONE 'UTC'
FROM bunyan_legacy_63bef50.reviews;

WITH legacy_records AS (
    SELECT record.*,
        CASE record_type
            WHEN 'user_suspend' THEN 'user_suspension'
            WHEN 'dispute_resolve' THEN 'dispute_resolution'
            ELSE record_type
        END AS canonical_type
    FROM bunyan_legacy_63bef50.administrative_records record
)
INSERT INTO public.administrative_records (record_id, admin_user_id, record_type, related_entity_type, related_entity_id, notes, created_at)
SELECT a.id, a.admin_user_id, a.canonical_type, a.related_entity_type, a.related_entity_id, a.notes, a.created_at AT TIME ZONE 'UTC'
FROM legacy_records a
JOIN public.users u ON u.user_id = a.admin_user_id AND u.system_role = 'admin'
WHERE a.canonical_type IN ('user_approval', 'user_rejection', 'user_suspension', 'user_reactivation', 'project_review', 'contract_audit', 'dispute_resolution', 'system_note')
  AND a.related_entity_type IN ('user', 'owner', 'provider', 'project', 'contract', 'dispute')
  AND a.related_entity_id > 0 AND length(trim(a.notes)) >= 5;

-- Keep new identities above all imported IDs and the old allocation, including archived-only rows.
DO $sequences$
DECLARE
    target record;
    old_sequence regclass;
    next_legacy_id bigint;
    next_table_id bigint;
BEGIN
    FOR target IN SELECT * FROM (VALUES
        ('locations', 'location_id'), ('users', 'user_id'), ('owners', 'owner_id'),
        ('service_providers', 'provider_id'), ('administrative_records', 'record_id'),
        ('construction_projects', 'project_id'), ('service_requests', 'request_id'),
        ('project_files', 'file_id'), ('service_offers', 'offer_id'), ('contracts', 'contract_id'),
        ('project_stages', 'stage_id'), ('stage_updates', 'update_id'), ('conversations', 'conversation_id'),
        ('messages', 'message_id'), ('message_attachments', 'attachment_id'), ('reviews', 'review_id')
    ) AS tables(table_name, id_column) LOOP
        old_sequence := pg_get_serial_sequence(format('bunyan_legacy_63bef50.%I', target.table_name), 'id');
        EXECUTE format('SELECT last_value + CASE WHEN is_called THEN 1 ELSE 0 END FROM %s', old_sequence) INTO next_legacy_id;
        EXECUTE format('SELECT coalesce(max(id), 0) + 1 FROM bunyan_legacy_63bef50.%I', target.table_name) INTO next_table_id;
        PERFORM setval(
            pg_get_serial_sequence(format('public.%I', target.table_name), target.id_column),
            greatest(next_legacy_id, next_table_id),
            false
        );
    END LOOP;
END
$sequences$;
