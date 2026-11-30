-- =============================================================================
-- FYXITERZ — 0010_fixes.sql
--
-- Two fixes for an already-deployed project (safe to run once; idempotent).
--
--   Bug #2 (SECURITY) — privilege escalation on public.profiles.
--     The RLS policy profiles_self_update lets any signed-in user update their
--     OWN row. RLS cannot compare the OLD value with the NEW one, so a customer
--     could set their own `role` to 'owner' (or flip `is_active`) and become
--     staff. 0007_grants.sql hands `authenticated` UPDATE on the whole table,
--     so we narrow that grant to the only columns a user may edit themselves.
--     Role / is_active changes still happen server-side through the staff Edge
--     Functions, which use service_role (service_role keeps full privileges).
--
--   Bug #3 — orders.status is missing 'refunded'.
--     update-order-status accepts the status 'refunded', but the orders.status
--     CHECK constraint (0001_schema.sql) does not list it, so the UPDATE failed
--     with a 500. The constraint is rebuilt to include it.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Bug #2 — restrict which profile columns a user may write directly.
-- -----------------------------------------------------------------------------
revoke update on public.profiles from authenticated;
grant update (full_name, phone, avatar_url) on public.profiles to authenticated;

-- -----------------------------------------------------------------------------
-- Bug #3 — rebuild orders.status check to match the Edge Function statuses.
-- -----------------------------------------------------------------------------
do $$
declare
  c record;
begin
  -- Drop every CHECK constraint on orders whose definition constrains `status`
  -- (the payment_status check starts with "(payment_status", so it is untouched).
  for c in
    select conname
      from pg_constraint
     where conrelid = 'public.orders'::regclass
       and contype = 'c'
       and pg_get_constraintdef(oid) like 'CHECK ((status = ANY%'
  loop
    execute format('alter table public.orders drop constraint %I', c.conname);
  end loop;
end $$;

alter table public.orders
  add constraint orders_status_check
  check (status in (
    'pending','paid','processing','completed',
    'cancelled','expired','failed','refunded'
  ));
