CREATE SCHEMA bunyan_legacy_63bef50;
REVOKE ALL ON SCHEMA bunyan_legacy_63bef50 FROM PUBLIC;

ALTER TABLE public.locations SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.users SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.owners SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.service_providers SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.provider_verifications SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.portfolio_items SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.construction_projects SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.service_requests SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.project_files SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.service_offers SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.contracts SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.project_stages SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.stage_updates SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.conversations SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.messages SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.message_attachments SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.reviews SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.administrative_records SET SCHEMA bunyan_legacy_63bef50;
ALTER TABLE public.bunyan_legacy_account_backfill SET SCHEMA bunyan_legacy_63bef50;

DO $dependencies$
BEGIN
    IF EXISTS (
        SELECT 1 FROM pg_constraint f
        JOIN pg_class source ON source.oid = f.conrelid
        JOIN pg_class target ON target.oid = f.confrelid
        WHERE f.contype = 'f'
            AND target.relnamespace = 'bunyan_legacy_63bef50'::regnamespace
            AND source.relnamespace <> target.relnamespace
    ) OR EXISTS (
        SELECT 1 FROM pg_depend d
        JOIN pg_class target ON target.oid = d.refobjid
        JOIN pg_rewrite rule ON rule.oid = d.objid
        JOIN pg_class view_relation ON view_relation.oid = rule.ev_class
        WHERE d.classid = 'pg_rewrite'::regclass AND d.refclassid = 'pg_class'::regclass
            AND target.relnamespace = 'bunyan_legacy_63bef50'::regnamespace
            AND view_relation.relnamespace <> target.relnamespace
    ) THEN
        RAISE EXCEPTION 'Custom foreign keys or views depend on legacy Bunyan tables. Reconcile those dependencies before migrating.';
    END IF;
END
$dependencies$;
