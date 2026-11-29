-- ============================================================================
-- Baseline schema for the rental-app project
-- Project ref: dbxsriopvtqdddbuysek
-- Generated from the live catalog on 2026-11-28.
--
-- This is the *first* migration for a project whose schema was previously
-- built by hand in the dashboard, so it describes the state as it exists.
-- It is written to be idempotent: every object is guarded with
-- IF NOT EXISTS / OR REPLACE, so applying it to the current database is a
-- no-op and applying it to a fresh project reproduces the schema.
--
-- NOT included here (cannot be owned by `postgres`, see notes at the bottom):
--   * storage.buckets row for 'property-images'
--   * storage.objects RLS policies
-- Those are documented as comments so the file stays the source of truth.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Tables
-- ---------------------------------------------------------------------------

create table if not exists public.profiles (
  id         uuid primary key references auth.users (id) on delete cascade,
  full_name  text,
  phone      text,
  avatar_url text,
  created_at timestamptz default now(),
  is_admin   boolean not null default false
);

create table if not exists public.properties (
  id              uuid primary key default gen_random_uuid(),
  owner_id        uuid not null references public.profiles (id) on delete cascade,
  title           text not null,
  description     text,
  address         text,
  city            text,
  price_per_month numeric not null,
  bedrooms        integer,
  bathrooms       integer,
  property_type   text,
  furnishing      text,
  amenities       text[] default '{}'::text[],
  images          text[] default '{}'::text[],
  is_available    boolean default true,
  created_at      timestamptz default now(),
  listing_type    text default 'rent',
  pincode         text,
  view_count      integer default 0,
  is_featured     boolean default false,
  status          text default 'active'
);

create table if not exists public.favorites (
  user_id     uuid not null references public.profiles (id) on delete cascade,
  property_id uuid not null references public.properties (id) on delete cascade,
  created_at  timestamptz default now(),
  primary key (user_id, property_id)
);

create table if not exists public.conversations (
  id          uuid primary key default gen_random_uuid(),
  property_id uuid references public.properties (id) on delete cascade,
  client_id   uuid references public.profiles (id) on delete cascade,
  owner_id    uuid references public.profiles (id) on delete cascade,
  created_at  timestamptz default now(),
  unique (property_id, client_id, owner_id)
);

create table if not exists public.messages (
  id              uuid primary key default gen_random_uuid(),
  conversation_id uuid references public.conversations (id) on delete cascade,
  sender_id       uuid references public.profiles (id) on delete cascade,
  body            text not null,
  created_at      timestamptz default now()
);

create table if not exists public.rental_requests (
  id          uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties (id) on delete cascade,
  client_id   uuid not null references public.profiles (id) on delete cascade,
  owner_id    uuid not null references public.profiles (id) on delete cascade,
  message     text,
  status      text default 'pending'
              check (status in ('pending', 'approved', 'rejected')),
  created_at  timestamptz default now()
);

create table if not exists public.maintenance_requests (
  id          uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties (id) on delete cascade,
  client_id   uuid not null references public.profiles (id) on delete cascade,
  owner_id    uuid not null references public.profiles (id) on delete cascade,
  issue       text not null,
  status      text default 'pending'
              check (status in ('pending', 'resolved')),
  created_at  timestamptz default now()
);

create table if not exists public.reviews (
  id          uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties (id) on delete cascade,
  reviewer_id uuid not null references public.profiles (id) on delete cascade,
  rating      integer not null check (rating >= 1 and rating <= 5),
  comment     text,
  created_at  timestamptz default now(),
  unique (property_id, reviewer_id)
);

create table if not exists public.reports (
  id          uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties (id) on delete cascade,
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  reason      text not null,
  created_at  timestamptz default now()
);

create table if not exists public.device_tokens (
  user_id    uuid not null references public.profiles (id) on delete cascade,
  token      text not null,
  platform   text,
  updated_at timestamptz default now(),
  primary key (user_id, token)
);

-- ---------------------------------------------------------------------------
-- 2. Indexes
-- ---------------------------------------------------------------------------

create index if not exists conversations_client_idx on public.conversations (client_id);
create index if not exists conversations_owner_idx on public.conversations (owner_id);
create index if not exists favorites_property_id_idx on public.favorites (property_id);
create index if not exists messages_conversation_idx on public.messages (conversation_id);
create index if not exists profiles_id_idx on public.profiles (id);
create index if not exists properties_city_idx on public.properties (city);
create index if not exists properties_owner_id_idx on public.properties (owner_id);
create index if not exists properties_price_idx on public.properties (price_per_month);
create index if not exists reviews_property_id_idx on public.reviews (property_id);

-- ---------------------------------------------------------------------------
-- 3. New-user trigger: mirror auth.users into public.profiles
-- ---------------------------------------------------------------------------

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
as $function$
begin
  insert into public.profiles (id, full_name)
  values (new.id, new.raw_user_meta_data ->> 'full_name');
  return new;
end;
$function$;

do $$
begin
  if not exists (
    select 1
    from pg_trigger
    where tgname = 'on_auth_user_created'
      and tgrelid = 'auth.users'::regclass
  ) then
    create trigger on_auth_user_created
      after insert on auth.users
      for each row execute function public.handle_new_user();
  end if;
end
$$;

-- NOTE: handle_new_user() is SECURITY DEFINER without a pinned search_path.
-- That is recorded here exactly as found; it is fixed in a later migration.

-- ---------------------------------------------------------------------------
-- 4. Row level security
-- ---------------------------------------------------------------------------

alter table public.profiles             enable row level security;
alter table public.properties           enable row level security;
alter table public.favorites            enable row level security;
alter table public.conversations        enable row level security;
alter table public.messages             enable row level security;
alter table public.rental_requests      enable row level security;
alter table public.maintenance_requests enable row level security;
alter table public.reviews              enable row level security;
alter table public.reports              enable row level security;
alter table public.device_tokens        enable row level security;

-- ---------------------------------------------------------------------------
-- 5. Policies
-- ---------------------------------------------------------------------------

-- profiles
drop policy if exists "Public profiles are viewable by everyone" on public.profiles;
create policy "Public profiles are viewable by everyone"
  on public.profiles for select
  to public
  using (true);

drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id);

-- properties
drop policy if exists "Available properties are viewable by everyone" on public.properties;
create policy "Available properties are viewable by everyone"
  on public.properties for select
  to anon, authenticated
  using (is_available = true);

drop policy if exists "Owners can view own properties" on public.properties;
create policy "Owners can view own properties"
  on public.properties for select
  to authenticated
  using ((select auth.uid()) = owner_id);

drop policy if exists "Owners can insert own properties" on public.properties;
create policy "Owners can insert own properties"
  on public.properties for insert
  to authenticated
  with check ((select auth.uid()) = owner_id);

drop policy if exists "Owners can update own properties" on public.properties;
create policy "Owners can update own properties"
  on public.properties for update
  to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);

drop policy if exists "Owners can delete own properties" on public.properties;
create policy "Owners can delete own properties"
  on public.properties for delete
  to authenticated
  using ((select auth.uid()) = owner_id);

-- favorites
drop policy if exists "Users manage own favorites" on public.favorites;
create policy "Users manage own favorites"
  on public.favorites for all
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- conversations
drop policy if exists "Participants can read conversations" on public.conversations;
create policy "Participants can read conversations"
  on public.conversations for select
  to authenticated
  using ((select auth.uid()) = client_id or (select auth.uid()) = owner_id);

drop policy if exists "Clients can create conversations" on public.conversations;
create policy "Clients can create conversations"
  on public.conversations for insert
  to authenticated
  with check ((select auth.uid()) = client_id);

-- messages
drop policy if exists "Participants can read messages" on public.messages;
create policy "Participants can read messages"
  on public.messages for select
  to authenticated
  using (
    exists (
      select 1
      from public.conversations c
      where c.id = messages.conversation_id
        and ((select auth.uid()) = c.client_id or (select auth.uid()) = c.owner_id)
    )
  );

drop policy if exists "Participants can send messages" on public.messages;
create policy "Participants can send messages"
  on public.messages for insert
  to authenticated
  with check (
    (select auth.uid()) = sender_id
    and exists (
      select 1
      from public.conversations c
      where c.id = messages.conversation_id
        and ((select auth.uid()) = c.client_id or (select auth.uid()) = c.owner_id)
    )
  );

-- rental_requests
drop policy if exists "Clients and Owners can view their requests" on public.rental_requests;
create policy "Clients and Owners can view their requests"
  on public.rental_requests for select
  to authenticated
  using (auth.uid() = client_id or auth.uid() = owner_id);

drop policy if exists "Clients can create requests" on public.rental_requests;
create policy "Clients can create requests"
  on public.rental_requests for insert
  to authenticated
  with check (auth.uid() = client_id);

drop policy if exists "Owners can update request status" on public.rental_requests;
create policy "Owners can update request status"
  on public.rental_requests for update
  to authenticated
  using (auth.uid() = owner_id);

-- maintenance_requests
drop policy if exists "Clients and Owners can view requests" on public.maintenance_requests;
create policy "Clients and Owners can view requests"
  on public.maintenance_requests for select
  to authenticated
  using (auth.uid() = client_id or auth.uid() = owner_id);

drop policy if exists "Clients can create requests" on public.maintenance_requests;
create policy "Clients can create requests"
  on public.maintenance_requests for insert
  to authenticated
  with check (auth.uid() = client_id);

drop policy if exists "Owners can update status" on public.maintenance_requests;
create policy "Owners can update status"
  on public.maintenance_requests for update
  to authenticated
  using (auth.uid() = owner_id);

-- reviews
drop policy if exists "Reviews are viewable by everyone" on public.reviews;
create policy "Reviews are viewable by everyone"
  on public.reviews for select
  to public
  using (true);

drop policy if exists "Users can insert own review" on public.reviews;
create policy "Users can insert own review"
  on public.reviews for insert
  to authenticated
  with check ((select auth.uid()) = reviewer_id);

drop policy if exists "Users can update own review" on public.reviews;
create policy "Users can update own review"
  on public.reviews for update
  to authenticated
  using ((select auth.uid()) = reviewer_id);

drop policy if exists "Users can delete own review" on public.reviews;
create policy "Users can delete own review"
  on public.reviews for delete
  to authenticated
  using ((select auth.uid()) = reviewer_id);

-- reports
drop policy if exists "Users can create reports" on public.reports;
create policy "Users can create reports"
  on public.reports for insert
  to authenticated
  with check (auth.uid() = reporter_id);

-- device_tokens
drop policy if exists "Users manage own device tokens" on public.device_tokens;
create policy "Users manage own device tokens"
  on public.device_tokens for all
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- ---------------------------------------------------------------------------
-- 6. Realtime
-- ---------------------------------------------------------------------------

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
exception
  when insufficient_privilege then
    raise notice 'Skipping realtime publication: insufficient privilege.';
end
$$;

-- ---------------------------------------------------------------------------
-- 7. Storage (documented only)
--
-- `postgres` is not a member of `supabase_storage_admin`, so it cannot create
-- policies on storage.objects or rows in storage.buckets. Reproduce these via
-- the dashboard (Storage -> Policies) or as the storage admin role.
--
--   bucket: property-images, public = true, no size limit, no mime allowlist
--
--   create policy "Anyone can view property images"
--     on storage.objects for select
--     to public
--     using (bucket_id = 'property-images');
--
--   create policy "Owners can upload property images"
--     on storage.objects for insert
--     to authenticated
--     with check (
--       bucket_id = 'property-images'
--       and (storage.foldername(name))[1] = (select auth.uid())::text
--     );
-- ---------------------------------------------------------------------------
