-- Phase 4: admin dashboard foundation.
--
-- The client must never be trusted to decide who is an admin. All dashboard
-- reads and moderation writes go through admin-only RPCs. The helper functions
-- live in a private (non-PostgREST-exposed) schema; the public functions are
-- thin SECURITY INVOKER wrappers so they do not become a public attack surface.

create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

-- Shared admin check. SECURITY DEFINER avoids recursive RLS on profiles and
-- keeps the lookup authoritative rather than relying on a client-side flag.
create or replace function private.is_admin(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles as p
    where p.id = p_user_id
      and p.is_admin
  );
$$;

revoke all on function private.is_admin(uuid) from public, anon;
grant execute on function private.is_admin(uuid) to authenticated;

create or replace function private.assert_admin()
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null or not private.is_admin(v_uid) then
    raise exception 'Admin access required'
      using errcode = '42501';
  end if;
end;
$$;

revoke all on function private.assert_admin() from public, anon;
grant execute on function private.assert_admin() to authenticated;

-- Aggregates that would otherwise need cross-table RLS exemptions.
create or replace function private.admin_dashboard_overview()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null or not private.is_admin(v_uid) then
    raise exception 'Admin access required'
      using errcode = '42501';
  end if;

  return jsonb_build_object(
    'profiles', (select count(*)::int from public.profiles),
    'admins', (select count(*)::int from public.profiles where is_admin),
    'properties', (select count(*)::int from public.properties),
    'available_properties',
      (select count(*)::int from public.properties where is_available),
    'unavailable_properties',
      (select count(*)::int from public.properties where not is_available),
    'featured_properties',
      (select count(*)::int from public.properties where is_featured),
    'reports', (select count(*)::int from public.reports),
    'pending_requests',
      (select count(*)::int from public.rental_requests where status = 'pending'),
    'maintenance_requests',
      (select count(*)::int from public.maintenance_requests),
    'reviews', (select count(*)::int from public.reviews),
    'messages', (select count(*)::int from public.messages),
    'average_rating',
      (select coalesce(round(avg(rating)::numeric, 1), 0) from public.reviews),
    'properties_by_city', coalesce((
      select jsonb_agg(
        jsonb_build_object('label', bucket, 'value', total)
        order by total desc, bucket
      )
      from (
        select
          coalesce(nullif(btrim(city), ''), 'Unknown') as bucket,
          count(*)::int as total
        from public.properties
        group by 1
      ) as city_counts
    ), '[]'::jsonb),
    'properties_by_type', coalesce((
      select jsonb_agg(
        jsonb_build_object('label', bucket, 'value', total)
        order by total desc, bucket
      )
      from (
        select
          coalesce(nullif(btrim(listing_type), ''), 'other') as bucket,
          count(*)::int as total
        from public.properties
        group by 1
      ) as type_counts
    ), '[]'::jsonb),
    'request_status', coalesce((
      select jsonb_agg(
        jsonb_build_object('label', bucket, 'value', total)
        order by total desc, bucket
      )
      from (
        select
          coalesce(nullif(btrim(status), ''), 'unknown') as bucket,
          count(*)::int as total
        from public.rental_requests
        group by 1
      ) as request_counts
    ), '[]'::jsonb)
  );
end;
$$;

revoke all on function private.admin_dashboard_overview() from public, anon;
grant execute on function private.admin_dashboard_overview() to authenticated;

-- Report queue with denormalised labels so the UI does not need extra reads.
create or replace function private.admin_reports()
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null or not private.is_admin(v_uid) then
    raise exception 'Admin access required'
      using errcode = '42501';
  end if;

  return query
    select jsonb_build_object(
      'id', r.id,
      'property_id', r.property_id,
      'property_title', coalesce(p.title, 'Deleted listing'),
      'reporter_id', r.reporter_id,
      'reporter_name', coalesce(nullif(btrim(pr.full_name), ''), 'Unknown'),
      'reason', r.reason,
      'created_at', r.created_at
    )
    from public.reports as r
    left join public.properties as p on p.id = r.property_id
    left join public.profiles as pr on pr.id = r.reporter_id
    order by r.created_at desc;
end;
$$;

revoke all on function private.admin_reports() from public, anon;
grant execute on function private.admin_reports() to authenticated;

create or replace function private.admin_dismiss_report(p_report_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_deleted int;
begin
  if v_uid is null or not private.is_admin(v_uid) then
    raise exception 'Admin access required'
      using errcode = '42501';
  end if;

  delete from public.reports where id = p_report_id;
  get diagnostics v_deleted = row_count;
  return v_deleted > 0;
end;
$$;

revoke all on function private.admin_dismiss_report(uuid) from public, anon;
grant execute on function private.admin_dismiss_report(uuid) to authenticated;

-- Resolve a report by removing its listing. The property id is looked up from
-- the report itself, so an admin cannot be tricked into deleting an unrelated
-- listing by passing a mismatched pair.
create or replace function private.admin_delete_listing(p_report_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_property_id uuid;
begin
  if v_uid is null or not private.is_admin(v_uid) then
    raise exception 'Admin access required'
      using errcode = '42501';
  end if;

  select r.property_id into v_property_id
  from public.reports as r
  where r.id = p_report_id;

  if not found then
    return false;
  end if;

  delete from public.properties where id = v_property_id;
  delete from public.reports where id = p_report_id;
  return true;
end;
$$;

revoke all on function private.admin_delete_listing(uuid) from public, anon;
grant execute on function private.admin_delete_listing(uuid) to authenticated;

-- Public, invoker-rights wrappers. PostgREST can call these; each one delegates
-- to a private function that performs the real authorisation.
create or replace function public.admin_dashboard_overview()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select private.admin_dashboard_overview();
$$;

create or replace function public.admin_reports()
returns setof jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select * from private.admin_reports();
$$;

create or replace function public.admin_dismiss_report(p_report_id uuid)
returns boolean
language sql
security invoker
set search_path = ''
as $$
  select private.admin_dismiss_report(p_report_id);
$$;

create or replace function public.admin_delete_listing(p_report_id uuid)
returns boolean
language sql
security invoker
set search_path = ''
as $$
  select private.admin_delete_listing(p_report_id);
$$;

revoke all on function public.admin_dashboard_overview() from public, anon;
revoke all on function public.admin_reports() from public, anon;
revoke all on function public.admin_dismiss_report(uuid) from public, anon;
revoke all on function public.admin_delete_listing(uuid) from public, anon;
grant execute on function public.admin_dashboard_overview() to authenticated;
grant execute on function public.admin_reports() to authenticated;
grant execute on function public.admin_dismiss_report(uuid) to authenticated;
grant execute on function public.admin_delete_listing(uuid) to authenticated;

-- A signed-in user could previously set is_admin = true on their own profile
-- because the UPDATE policy only checked ownership. Keep the role unchanged
-- unless the caller is already an admin.
drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check (
    (select auth.uid()) = id and (
      is_admin = false or private.is_admin((select auth.uid()))
    )
  );

-- Match the report INSERT policy with the initplan-safe auth.uid() form.
drop policy if exists "Users can create reports" on public.reports;
create policy "Users can create reports"
  on public.reports for insert
  to authenticated
  with check ((select auth.uid()) = reporter_id);

-- The new-user trigger function does not need to be callable over the API.
revoke all on function public.handle_new_user() from public, anon, authenticated;

notify pgrst, 'reload schema';
