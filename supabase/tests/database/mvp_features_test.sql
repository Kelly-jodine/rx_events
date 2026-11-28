begin;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(34);

select has_table('public', 'event_reservations', 'reservation table is installed');
select has_table('public', 'reservation_attendees', 'attendee table is installed');
select has_table('public', 'organization_staff_contacts', 'staff contacts table is installed');
select ok(
  (select relrowsecurity from pg_catalog.pg_class where oid = 'public.event_reservations'::regclass),
  'reservations have row-level security enabled'
);
select ok(
  (select relrowsecurity from pg_catalog.pg_class where oid = 'public.reservation_attendees'::regclass),
  'attendees have row-level security enabled'
);
select ok(
  (select relrowsecurity from pg_catalog.pg_class where oid = 'public.organization_staff_contacts'::regclass),
  'staff contacts have row-level security enabled'
);
select ok(
  not has_table_privilege('anon', 'public.event_reservations', 'select'),
  'anonymous users cannot select reservation data'
);
select ok(
  has_table_privilege('authenticated', 'public.event_reservations', 'select'),
  'authenticated users can select only rows allowed by RLS'
);

insert into auth.users (
  id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
values
  ('10000000-0000-0000-0000-000000000001', 'authenticated', 'authenticated', 'mvp-owner@example.invalid', '', now(), '{}'::jsonb, '{}'::jsonb, now(), now()),
  ('10000000-0000-0000-0000-000000000002', 'authenticated', 'authenticated', 'mvp-other-owner@example.invalid', '', now(), '{}'::jsonb, '{}'::jsonb, now(), now()),
  ('10000000-0000-0000-0000-000000000003', 'authenticated', 'authenticated', 'mvp-member@example.invalid', '', now(), '{}'::jsonb, '{}'::jsonb, now(), now());

select is(
  (select count(*)::integer from public.profiles
   where id = '10000000-0000-0000-0000-000000000001'),
  1,
  'creating an Auth user automatically creates a profile'
);

set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select set_config('request.jwt.claims', '{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
select public.create_organization('MVP Test Organization');
select set_config(
  'test.mvp_organization',
  (select organization_id::text from public.organization_members where user_id = (select auth.uid())),
  true
);

insert into public.events (
  organization_id, created_by, title, starts_at, ends_at, timezone, capacity, status
)
values (
  current_setting('test.mvp_organization')::uuid,
  (select auth.uid()),
  'MVP Capacity Event',
  now() + interval '2 days',
  now() + interval '2 days 3 hours',
  'Asia/Kolkata',
  2,
  'published'
);
select set_config(
  'test.mvp_event',
  (select id::text from public.events where title = 'MVP Capacity Event'),
  true
);

reset role;
insert into public.organization_members (organization_id, user_id, role)
values (
  current_setting('test.mvp_organization')::uuid,
  '10000000-0000-0000-0000-000000000003',
  'member'
);
set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select set_config('request.jwt.claims', '{"sub":"10000000-0000-0000-0000-000000000002","role":"authenticated"}', true);
select public.create_organization('MVP Other Organization');
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select set_config('request.jwt.claims', '{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated"}', true);

select lives_ok(
  $$insert into public.event_reservations (
      event_id, contact_name, contact_email, quantity
    ) values (
      current_setting('test.mvp_event')::uuid,
      'MVP Guest', 'mvp-guest@example.invalid', 2
    )$$,
  'an organization owner can create a reservation within event capacity'
);
select set_config(
  'test.mvp_reservation',
  (select id::text from public.event_reservations where contact_email = 'mvp-guest@example.invalid'),
  true
);
select lives_ok(
  $$insert into public.reservation_attendees (
      reservation_id, full_name, email
    ) values (
      current_setting('test.mvp_reservation')::uuid,
      'MVP Attendee', 'person@example.de'
    )$$,
  'an owner can add a participant to a reservation'
);
select throws_ok(
  $$insert into public.reservation_attendees (
      reservation_id, full_name, email
    ) values (
      current_setting('test.mvp_reservation')::uuid,
      'Duplicate Person', 'PERSON@EXAMPLE.DE'
    )$$,
  '23505',
  null::text,
  'the same email cannot be added twice to one reservation'
);
select lives_ok(
  $$insert into public.reservation_attendees (
      reservation_id, full_name, email
    ) values (
      current_setting('test.mvp_reservation')::uuid,
      'Second Attendee', 'person@example.dev'
    )$$,
  'the attendee email index preserves a trailing v instead of trimming it'
);
select lives_ok(
  $$update public.reservation_attendees
      set full_name = 'v'
      where reservation_id = current_setting('test.mvp_reservation')::uuid
        and email = 'person@example.dev'$$,
  'a literal v is accepted as an attendee name'
);
select throws_ok(
  $$update public.reservation_attendees
      set full_name = E'\013'
      where reservation_id = current_setting('test.mvp_reservation')::uuid
        and email = 'person@example.dev'$$,
  '23514',
  null::text,
  'a vertical tab alone is rejected as an attendee name'
);
select throws_ok(
  $$update public.reservation_attendees
      set checked_in_at = now()
      where reservation_id = current_setting('test.mvp_reservation')::uuid$$,
  '23514',
  null::text,
  'a pending reservation attendee cannot be checked in'
);
select lives_ok(
  $$update public.event_reservations
      set status = 'confirmed'
      where id = current_setting('test.mvp_reservation')::uuid$$,
  'a pending reservation can be confirmed'
);
select lives_ok(
  $$update public.reservation_attendees
      set checked_in_at = now()
      where reservation_id = current_setting('test.mvp_reservation')::uuid$$,
  'an attendee on a confirmed reservation can be checked in'
);
select throws_ok(
  $$update public.event_reservations
      set status = 'pending'
      where id = current_setting('test.mvp_reservation')::uuid$$,
  '23514',
  null::text,
  'a confirmed reservation cannot transition back to pending'
);
select throws_ok(
  $$insert into public.event_reservations (
      event_id, contact_name, contact_email, quantity
    ) values (
      current_setting('test.mvp_event')::uuid,
      'Over Capacity Guest', 'over-capacity@example.invalid', 1
    )$$,
  '23514',
  null::text,
  'active reservations cannot exceed event capacity'
);
select lives_ok(
  $$insert into public.organization_staff_contacts (
      organization_id, full_name, email, position
    ) values (
      current_setting('test.mvp_organization')::uuid,
      'MVP Staff Contact', 'mvp-staff@example.invalid', 'Coordinator'
    )$$,
  'an organization owner can add a staff contact'
);
update public.events set capacity = 10
where id = current_setting('test.mvp_event')::uuid;
update public.event_reservations set quantity = 3
where id = current_setting('test.mvp_reservation')::uuid;

select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);
select set_config('request.jwt.claims', '{"sub":"10000000-0000-0000-0000-000000000002","role":"authenticated"}', true);
select is(
  (select count(*)::integer from public.event_reservations),
  0,
  'a different organization owner cannot read reservations from this organization'
);
select is(
  (select count(*)::integer from public.organization_staff_contacts),
  0,
  'a different organization owner cannot read staff contacts from this organization'
);
select throws_ok(
  $$insert into public.event_reservations (
      event_id, contact_name, contact_email, quantity
    ) values (
      current_setting('test.mvp_event')::uuid,
      'Unauthorized Guest', 'unauthorized@example.invalid', 1
    )$$,
  '42501',
  null::text,
  'a different organization owner cannot add reservations to this event'
);
select throws_ok(
  $$insert into public.reservation_attendees (
      reservation_id, full_name, email
    ) values (
      current_setting('test.mvp_reservation')::uuid,
      'Unauthorized Attendee', 'unauthorized-attendee@example.invalid'
    )$$,
  '42501',
  null::text,
  'a different organization owner cannot add attendees to this reservation'
);
update public.event_reservations
  set contact_name = 'Owner B edit'
  where id = current_setting('test.mvp_reservation')::uuid;
delete from public.event_reservations
  where id = current_setting('test.mvp_reservation')::uuid;
update public.reservation_attendees
  set full_name = 'Owner B edit'
  where reservation_id = current_setting('test.mvp_reservation')::uuid;
delete from public.reservation_attendees
  where reservation_id = current_setting('test.mvp_reservation')::uuid;
update public.organization_staff_contacts
  set full_name = 'Owner B edit'
  where organization_id = current_setting('test.mvp_organization')::uuid;
delete from public.organization_staff_contacts
  where organization_id = current_setting('test.mvp_organization')::uuid;

select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select set_config('request.jwt.claims', '{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
select is(
  (select contact_name from public.event_reservations where id = current_setting('test.mvp_reservation')::uuid),
  'MVP Guest',
  'a different organization owner cannot update or delete a reservation'
);
select is(
  (select full_name from public.reservation_attendees
   where reservation_id = current_setting('test.mvp_reservation')::uuid
     and email = 'person@example.de'),
  'MVP Attendee',
  'a different organization owner cannot update or delete an attendee'
);
select is(
  (select full_name from public.organization_staff_contacts where organization_id = current_setting('test.mvp_organization')::uuid),
  'MVP Staff Contact',
  'a different organization owner cannot update or delete a staff contact'
);

select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);
select set_config('request.jwt.claims', '{"sub":"10000000-0000-0000-0000-000000000003","role":"authenticated"}', true);
select is(
  (select count(*)::integer from public.event_reservations),
  0,
  'a member cannot read owner-only reservation records'
);
select is(
  (select count(*)::integer from public.organization_staff_contacts),
  0,
  'a member cannot read owner-only staff contact records'
);
select throws_ok(
  $$insert into public.event_reservations (
      event_id, contact_name, contact_email, quantity
    ) values (
      current_setting('test.mvp_event')::uuid,
      'Member Guest', 'member@example.invalid', 1
    )$$,
  '42501',
  null::text,
  'a member cannot create owner-managed reservations'
);
update public.event_reservations
  set contact_name = 'Member edit'
  where id = current_setting('test.mvp_reservation')::uuid;
delete from public.event_reservations
  where id = current_setting('test.mvp_reservation')::uuid;
update public.reservation_attendees
  set full_name = 'Member edit'
  where reservation_id = current_setting('test.mvp_reservation')::uuid;
delete from public.reservation_attendees
  where reservation_id = current_setting('test.mvp_reservation')::uuid;
update public.organization_staff_contacts
  set full_name = 'Member edit'
  where organization_id = current_setting('test.mvp_organization')::uuid;
delete from public.organization_staff_contacts
  where organization_id = current_setting('test.mvp_organization')::uuid;

select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select set_config('request.jwt.claims', '{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
select is(
  (select contact_name from public.event_reservations where id = current_setting('test.mvp_reservation')::uuid),
  'MVP Guest',
  'a member cannot update or delete a reservation'
);
select is(
  (select full_name from public.reservation_attendees
   where reservation_id = current_setting('test.mvp_reservation')::uuid
     and email = 'person@example.de'),
  'MVP Attendee',
  'a member cannot update or delete an attendee'
);
select is(
  (select full_name from public.organization_staff_contacts where organization_id = current_setting('test.mvp_organization')::uuid),
  'MVP Staff Contact',
  'a member cannot update or delete a staff contact'
);

select * from finish();
rollback;
