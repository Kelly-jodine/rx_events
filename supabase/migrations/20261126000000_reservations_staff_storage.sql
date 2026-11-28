-- Additive MVP domain tables. The initial core migration is intentionally
-- left unchanged. Staff contacts are not Auth users and receive no access.

create or replace function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    nullif(pg_catalog.btrim(coalesce(new.raw_user_meta_data ->> 'display_name', '')), '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

revoke all on function private.handle_new_auth_user() from public, anon, authenticated;

create trigger on_auth_user_created_create_profile
after insert on auth.users
for each row execute function private.handle_new_auth_user();

-- Cover Auth users that existed before the trigger was installed, without
-- overwriting profile data already supplied by the application.
insert into public.profiles (id, display_name)
select
  auth_user.id,
  nullif(
    pg_catalog.btrim(coalesce(auth_user.raw_user_meta_data ->> 'display_name', '')),
    ''
  )
from auth.users as auth_user
on conflict (id) do nothing;

create table public.event_reservations (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  created_by uuid default auth.uid()
    references auth.users(id) on delete set null,
  contact_name text not null,
  contact_email text not null,
  contact_phone text,
  quantity integer not null default 1,
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint event_reservations_name_not_blank
    check (char_length(btrim(contact_name, E' \t\n\r\f\013')) > 0),
  constraint event_reservations_email_not_blank
    check (char_length(btrim(contact_email, E' \t\n\r\f\013')) > 0),
  constraint event_reservations_quantity_positive check (quantity > 0),
  constraint event_reservations_status
    check (status in ('pending', 'confirmed', 'rejected', 'cancelled'))
);

create index event_reservations_event_created_idx
  on public.event_reservations (event_id, created_at desc);
create index event_reservations_status_idx
  on public.event_reservations (status);

create table public.reservation_attendees (
  id uuid primary key default gen_random_uuid(),
  reservation_id uuid not null
    references public.event_reservations(id) on delete cascade,
  full_name text not null,
  email text,
  phone text,
  checked_in_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint reservation_attendees_name_not_blank
    check (char_length(btrim(full_name, E' \t\n\r\f\013')) > 0),
  constraint reservation_attendees_email_not_blank
    check (
      email is null
      or char_length(btrim(email, E' \t\n\r\f\013')) > 0
    )
);

create index reservation_attendees_reservation_idx
  on public.reservation_attendees (reservation_id, created_at);
create unique index reservation_attendees_reservation_email_unique
  on public.reservation_attendees (
    reservation_id,
    pg_catalog.lower(pg_catalog.btrim(email, E' \t\n\r\f\013'))
  )
  where email is not null
    and char_length(btrim(email, E' \t\n\r\f\013')) > 0;

create table public.organization_staff_contacts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null
    references public.organizations(id) on delete cascade,
  full_name text not null,
  email text,
  phone text,
  position text,
  is_active boolean not null default true,
  created_by uuid not null default auth.uid()
    references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint organization_staff_contacts_name_not_blank
    check (char_length(btrim(full_name, E' \t\n\r\f\013')) > 0)
);

create index organization_staff_contacts_org_active_idx
  on public.organization_staff_contacts (organization_id, is_active, full_name);

create or replace function private.is_event_owner(p_event_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.events as event_row
    join public.organization_members as member_row
      on member_row.organization_id = event_row.organization_id
    where event_row.id = p_event_id
      and member_row.user_id = (select auth.uid())
      and member_row.role = 'owner'
  );
$$;

create or replace function private.is_reservation_owner(p_reservation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.event_reservations as reservation_row
    join public.events as event_row on event_row.id = reservation_row.event_id
    join public.organization_members as member_row
      on member_row.organization_id = event_row.organization_id
    where reservation_row.id = p_reservation_id
      and member_row.user_id = (select auth.uid())
      and member_row.role = 'owner'
  );
$$;

create or replace function private.folder_is_organization_member(p_folder text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.organizations as organization_row
    where organization_row.id::text = p_folder
      and private.is_organization_member(organization_row.id)
  );
$$;

create or replace function private.folder_is_organization_owner(p_folder text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.organizations as organization_row
    where organization_row.id::text = p_folder
      and private.is_organization_owner(organization_row.id)
  );
$$;

revoke all on function private.is_event_owner(uuid) from public, anon, authenticated;
revoke all on function private.is_reservation_owner(uuid) from public, anon, authenticated;
revoke all on function private.folder_is_organization_member(text) from public, anon, authenticated;
revoke all on function private.folder_is_organization_owner(text) from public, anon, authenticated;
grant usage on schema private to authenticated;
grant execute on function private.is_event_owner(uuid) to authenticated;
grant execute on function private.is_reservation_owner(uuid) to authenticated;
grant execute on function private.folder_is_organization_member(text) to authenticated;
grant execute on function private.folder_is_organization_owner(text) to authenticated;

create or replace function private.enforce_reservation_capacity()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  event_capacity integer;
  event_status text;
  booked_quantity bigint;
  attendee_count bigint;
  excluded_reservation_id uuid;
begin
  if tg_op = 'UPDATE' then
    if new.event_id <> old.event_id then
      raise exception using errcode = '23514',
        message = 'A reservation cannot be moved to another event.';
    end if;
    excluded_reservation_id := old.id;
    if old.status <> new.status and not (
      (old.status = 'pending' and new.status in ('confirmed', 'rejected', 'cancelled'))
      or (old.status = 'confirmed' and new.status = 'cancelled')
    ) then
      raise exception using errcode = '23514',
        message = 'This reservation status transition is not allowed.';
    end if;

    select count(*) into attendee_count
      from public.reservation_attendees
      where reservation_id = old.id;
    if new.quantity < attendee_count then
      raise exception using errcode = '23514',
        message = 'Reservation quantity cannot be less than its attendee count.';
    end if;
  end if;

  if new.status in ('pending', 'confirmed') then
    select event_row.capacity, event_row.status
      into event_capacity, event_status
      from public.events as event_row
      where event_row.id = new.event_id
      for update;

    if event_status is null or event_status <> 'published' then
      raise exception using errcode = '23514',
        message = 'Reservations are only allowed for published events.';
    end if;

    if event_capacity is not null then
      select coalesce(sum(reservation_row.quantity), 0)
        into booked_quantity
        from public.event_reservations as reservation_row
        where reservation_row.event_id = new.event_id
          and reservation_row.status in ('pending', 'confirmed')
          and reservation_row.id is distinct from excluded_reservation_id;
      if booked_quantity + new.quantity > event_capacity then
        raise exception using errcode = '23514',
          message = 'The event capacity would be exceeded.';
      end if;
    end if;
  end if;

  new.updated_at := pg_catalog.now();
  return new;
end;
$$;

revoke all on function private.enforce_reservation_capacity() from public, anon, authenticated;

create trigger event_reservations_capacity_and_status
before insert or update on public.event_reservations
for each row execute function private.enforce_reservation_capacity();

create or replace function private.enforce_event_capacity_update()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  reserved_quantity bigint;
begin
  if new.capacity is not null then
    select coalesce(sum(reservation_row.quantity), 0)
      into reserved_quantity
      from public.event_reservations as reservation_row
      where reservation_row.event_id = new.id
        and reservation_row.status in ('pending', 'confirmed');
    if reserved_quantity > new.capacity then
      raise exception using errcode = '23514',
        message = 'Event capacity cannot be lower than active reservations.';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function private.enforce_event_capacity_update() from public, anon, authenticated;
create trigger events_capacity_cannot_underflow_reservations
before update of capacity on public.events
for each row execute function private.enforce_event_capacity_update();

create or replace function private.enforce_attendee_quantity()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  reservation_quantity integer;
  reservation_status text;
  attendee_count bigint;
  excluded_attendee_id uuid;
begin
  if tg_op = 'UPDATE' then
    if new.reservation_id <> old.reservation_id then
      raise exception using errcode = '23514',
        message = 'An attendee cannot be moved to another reservation.';
    end if;
    excluded_attendee_id := old.id;
  end if;

  perform 1 from public.event_reservations
    where id = new.reservation_id
    for update;
  select quantity, status into reservation_quantity, reservation_status
    from public.event_reservations
    where id = new.reservation_id;
  if reservation_status is null or reservation_status in ('rejected', 'cancelled') then
    raise exception using errcode = '23514',
      message = 'Attendees require a pending or confirmed reservation.';
  end if;
  if new.checked_in_at is not null and reservation_status <> 'confirmed' then
    raise exception using errcode = '23514',
      message = 'Only a confirmed reservation attendee can be checked in.';
  end if;
  select count(*) into attendee_count
    from public.reservation_attendees
    where reservation_id = new.reservation_id
      and id is distinct from excluded_attendee_id;

  if attendee_count >= reservation_quantity then
    raise exception using errcode = '23514',
      message = 'The reservation already contains the maximum number of attendees.';
  end if;

  new.updated_at := pg_catalog.now();
  return new;
end;
$$;

revoke all on function private.enforce_attendee_quantity() from public, anon, authenticated;
create trigger reservation_attendees_quantity_limit
before insert or update on public.reservation_attendees
for each row execute function private.enforce_attendee_quantity();

create trigger reservation_attendees_set_updated_at
before update on public.reservation_attendees
for each row execute function public.set_updated_at();

create trigger organization_staff_contacts_set_updated_at
before update on public.organization_staff_contacts
for each row execute function public.set_updated_at();

alter table public.event_reservations enable row level security;
alter table public.reservation_attendees enable row level security;
alter table public.organization_staff_contacts enable row level security;

create policy event_reservations_owner_select
  on public.event_reservations for select to authenticated
  using (private.is_event_owner(event_id));
create policy event_reservations_owner_insert
  on public.event_reservations for insert to authenticated
  with check (
    private.is_event_owner(event_id)
    and created_by = (select auth.uid())
  );
create policy event_reservations_owner_update
  on public.event_reservations for update to authenticated
  using (private.is_event_owner(event_id))
  with check (private.is_event_owner(event_id));
create policy event_reservations_owner_delete
  on public.event_reservations for delete to authenticated
  using (private.is_event_owner(event_id));

create policy reservation_attendees_owner_select
  on public.reservation_attendees for select to authenticated
  using (private.is_reservation_owner(reservation_id));
create policy reservation_attendees_owner_insert
  on public.reservation_attendees for insert to authenticated
  with check (private.is_reservation_owner(reservation_id));
create policy reservation_attendees_owner_update
  on public.reservation_attendees for update to authenticated
  using (private.is_reservation_owner(reservation_id))
  with check (private.is_reservation_owner(reservation_id));
create policy reservation_attendees_owner_delete
  on public.reservation_attendees for delete to authenticated
  using (private.is_reservation_owner(reservation_id));

create policy organization_staff_contacts_owner_select
  on public.organization_staff_contacts for select to authenticated
  using (private.is_organization_owner(organization_id));
create policy organization_staff_contacts_owner_insert
  on public.organization_staff_contacts for insert to authenticated
  with check (
    private.is_organization_owner(organization_id)
    and created_by = (select auth.uid())
  );
create policy organization_staff_contacts_owner_update
  on public.organization_staff_contacts for update to authenticated
  using (private.is_organization_owner(organization_id))
  with check (private.is_organization_owner(organization_id));
create policy organization_staff_contacts_owner_delete
  on public.organization_staff_contacts for delete to authenticated
  using (private.is_organization_owner(organization_id));

revoke all on table public.event_reservations, public.reservation_attendees,
  public.organization_staff_contacts from anon, authenticated;
grant select on public.event_reservations, public.reservation_attendees,
  public.organization_staff_contacts to authenticated;
grant insert (event_id, contact_name, contact_email, contact_phone, quantity)
  on public.event_reservations to authenticated;
grant update (contact_name, contact_email, contact_phone, quantity, status)
  on public.event_reservations to authenticated;
grant delete on public.event_reservations to authenticated;
grant insert (reservation_id, full_name, email, phone)
  on public.reservation_attendees to authenticated;
grant update (full_name, email, phone, checked_in_at)
  on public.reservation_attendees to authenticated;
grant delete on public.reservation_attendees to authenticated;
grant insert (organization_id, full_name, email, phone, position)
  on public.organization_staff_contacts to authenticated;
grant update (full_name, email, phone, position, is_active)
  on public.organization_staff_contacts to authenticated;
grant delete on public.organization_staff_contacts to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('event-images', 'event-images', false, 5242880,
    array['image/jpeg', 'image/png', 'image/webp']::text[]),
  ('profile-avatars', 'profile-avatars', false, 2097152,
    array['image/jpeg', 'image/png', 'image/webp']::text[])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy event_images_member_read
  on storage.objects for select to authenticated
  using (
    bucket_id = 'event-images'
    and private.folder_is_organization_member((storage.foldername(name))[1])
  );
create policy event_images_owner_insert
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'event-images'
    and private.folder_is_organization_owner((storage.foldername(name))[1])
  );
create policy event_images_owner_update
  on storage.objects for update to authenticated
  using (
    bucket_id = 'event-images'
    and private.folder_is_organization_owner((storage.foldername(name))[1])
  )
  with check (
    bucket_id = 'event-images'
    and private.folder_is_organization_owner((storage.foldername(name))[1])
  );
create policy event_images_owner_delete
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'event-images'
    and private.folder_is_organization_owner((storage.foldername(name))[1])
  );

create policy profile_avatars_owner_read
  on storage.objects for select to authenticated
  using (
    bucket_id = 'profile-avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy profile_avatars_owner_insert
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'profile-avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy profile_avatars_owner_update
  on storage.objects for update to authenticated
  using (
    bucket_id = 'profile-avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'profile-avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy profile_avatars_owner_delete
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'profile-avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
