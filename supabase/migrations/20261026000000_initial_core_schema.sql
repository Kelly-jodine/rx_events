-- Initial multi-organization data foundation for Rx Events.
-- Authenticated clients receive access only through the RLS policies below.
-- The trim set matches Dart String.trim(): Unicode White_Space plus U+FEFF.

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  phone text,
  avatar_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_by uuid not null references auth.users (id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint organizations_name_length
    check (
      char_length(
        btrim(
          name,
          U&' \0009\000A\000B\000C\000D\0085\00A0\1680\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200A\2028\2029\202F\205F\3000\FEFF'
        )
      ) between 1 and 120
    )
);

create table public.organization_members (
  organization_id uuid not null
    references public.organizations (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role text not null default 'member',
  created_at timestamptz not null default now(),
  primary key (organization_id, user_id),
  constraint organization_members_role
    check (role in ('owner', 'member'))
);

create table public.events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null
    references public.organizations (id) on delete restrict,
  created_by uuid not null references auth.users (id) on delete restrict,
  title text not null,
  description text,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  timezone text not null default 'UTC',
  location text,
  capacity integer,
  status text not null default 'draft',
  image_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint events_title_length
    check (
      char_length(
        btrim(
          title,
          U&' \0009\000A\000B\000C\000D\0085\00A0\1680\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200A\2028\2029\202F\205F\3000\FEFF'
        )
      ) between 1 and 160
    ),
  constraint events_end_after_start
    check (ends_at > starts_at),
  constraint events_timezone_not_empty
    check (
      char_length(
        btrim(
          timezone,
          U&' \0009\000A\000B\000C\000D\0085\00A0\1680\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200A\2028\2029\202F\205F\3000\FEFF'
        )
      ) > 0
    ),
  constraint events_capacity_positive
    check (capacity is null or capacity > 0),
  constraint events_status
    check (status in ('draft', 'published', 'cancelled'))
);

create index organization_members_user_id_idx
  on public.organization_members (user_id);

create unique index organization_members_one_owner_idx
  on public.organization_members (organization_id)
  where role = 'owner';

create index events_organization_starts_at_idx
  on public.events (organization_id, starts_at);

-- These boolean helpers are SECURITY DEFINER to avoid recursive RLS when
-- policies inspect organization_members. They only answer for auth.uid().
create schema if not exists private;

revoke all on schema private from public, anon, authenticated;
grant usage on schema private to authenticated;

create function private.is_organization_member(p_organization_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.organization_members as member_row
    where member_row.organization_id = p_organization_id
      and member_row.user_id = (select auth.uid())
  );
$$;

create function private.is_organization_owner(p_organization_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.organization_members as member_row
    where member_row.organization_id = p_organization_id
      and member_row.user_id = (select auth.uid())
      and member_row.role = 'owner'
  );
$$;

revoke all on function private.is_organization_member(uuid)
  from public, anon, authenticated;
revoke all on function private.is_organization_owner(uuid)
  from public, anon, authenticated;
grant execute on function private.is_organization_member(uuid) to authenticated;
grant execute on function private.is_organization_owner(uuid) to authenticated;

-- A single RPC call creates both rows in one PostgreSQL transaction. There is
-- no direct client INSERT grant on either table, so clients cannot self-assign
-- the owner role.
create function public.create_organization(p_name text)
returns public.organizations
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  created_organization public.organizations;
begin
  if current_user_id is null then
    raise exception using
      errcode = '42501',
      message = 'Authentication is required to create an organization.';
  end if;

  if p_name is null
     or char_length(
       btrim(
         p_name,
         U&' \0009\000A\000B\000C\000D\0085\00A0\1680\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200A\2028\2029\202F\205F\3000\FEFF'
       )
     ) not between 1 and 120 then
    raise exception using
      errcode = '22023',
      message = 'Organization name must contain between 1 and 120 characters.';
  end if;

  insert into public.organizations (name, created_by)
  values (
    btrim(
      p_name,
      U&' \0009\000A\000B\000C\000D\0085\00A0\1680\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200A\2028\2029\202F\205F\3000\FEFF'
    ),
    current_user_id
  )
  returning * into created_organization;

  insert into public.organization_members (organization_id, user_id, role)
  values (created_organization.id, current_user_id, 'owner');

  return created_organization;
end;
$$;

revoke all on function public.create_organization(text) from public, anon;
grant execute on function public.create_organization(text) to authenticated;

create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := pg_catalog.now();
  return new;
end;
$$;

revoke all on function public.set_updated_at() from public, anon, authenticated;

create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

create trigger organizations_set_updated_at
before update on public.organizations
for each row execute function public.set_updated_at();

create trigger events_set_updated_at
before update on public.events
for each row execute function public.set_updated_at();

alter table public.profiles enable row level security;
alter table public.organizations enable row level security;
alter table public.organization_members enable row level security;
alter table public.events enable row level security;

create policy profiles_select_own
  on public.profiles for select to authenticated
  using (id = (select auth.uid()));

create policy profiles_insert_own
  on public.profiles for insert to authenticated
  with check (id = (select auth.uid()));

create policy profiles_update_own
  on public.profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy organizations_select_member
  on public.organizations for select to authenticated
  using (private.is_organization_member(id));

create policy organizations_update_owner
  on public.organizations for update to authenticated
  using (private.is_organization_owner(id))
  with check (private.is_organization_owner(id));

create policy organization_members_select_self_or_owner
  on public.organization_members for select to authenticated
  using (
    user_id = (select auth.uid())
    or private.is_organization_owner(organization_id)
  );

create policy events_select_member
  on public.events for select to authenticated
  using (private.is_organization_member(organization_id));

create policy events_insert_owner
  on public.events for insert to authenticated
  with check (
    private.is_organization_owner(organization_id)
    and created_by = (select auth.uid())
  );

create policy events_update_owner
  on public.events for update to authenticated
  using (private.is_organization_owner(organization_id))
  with check (private.is_organization_owner(organization_id));

-- Replace any broad default grants with the smallest client-facing grants.
revoke all on table public.profiles from anon, authenticated;
revoke all on table public.organizations from anon, authenticated;
revoke all on table public.organization_members from anon, authenticated;
revoke all on table public.events from anon, authenticated;

grant select on table public.profiles to authenticated;
grant insert (id, display_name, phone, avatar_path)
  on table public.profiles to authenticated;
grant update (display_name, phone, avatar_path)
  on table public.profiles to authenticated;

grant select on table public.organizations to authenticated;
grant update (name) on table public.organizations to authenticated;

grant select on table public.organization_members to authenticated;

grant select on table public.events to authenticated;
grant insert (
  organization_id,
  created_by,
  title,
  description,
  starts_at,
  ends_at,
  timezone,
  location,
  capacity,
  status,
  image_path
) on table public.events to authenticated;
grant update (
  title,
  description,
  starts_at,
  ends_at,
  timezone,
  location,
  capacity,
  status,
  image_path
) on table public.events to authenticated;
