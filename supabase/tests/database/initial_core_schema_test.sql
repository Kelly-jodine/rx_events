begin;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(38);

insert into auth.users (
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at
)
values
  (
    '00000000-0000-0000-0000-000000000001',
    'authenticated',
    'authenticated',
    'owner-a@example.invalid',
    '',
    now(),
    '{}'::jsonb,
    '{}'::jsonb,
    now(),
    now()
  ),
  (
    '00000000-0000-0000-0000-000000000002',
    'authenticated',
    'authenticated',
    'member-a@example.invalid',
    '',
    now(),
    '{}'::jsonb,
    '{}'::jsonb,
    now(),
    now()
  ),
  (
    '00000000-0000-0000-0000-000000000003',
    'authenticated',
    'authenticated',
    'owner-b@example.invalid',
    '',
    now(),
    '{}'::jsonb,
    '{}'::jsonb,
    now(),
    now()
  );

set local role authenticated;
select set_config(
  'request.jwt.claim.sub',
  '00000000-0000-0000-0000-000000000001',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-000000000001","role":"authenticated"}',
  true
);

select public.create_organization('Organization A');
select set_config(
  'test.organization_a',
  (
    select id::text
    from public.organizations
    where created_by = (select auth.uid())
      and name = 'Organization A'
  ),
  true
);
select is(
  (select count(*)::integer from public.organizations
   where id = current_setting('test.organization_a')::uuid),
  1,
  'organization creation creates the organization row'
);
select is(
  (select role from public.organization_members
   where organization_id = current_setting('test.organization_a')::uuid
     and user_id = (select auth.uid())),
  'owner',
  'organization creation atomically creates its owner membership'
);

with inserted_event as (
  insert into public.events (
    organization_id,
    created_by,
    title,
    starts_at,
    ends_at,
    timezone,
    status
  )
  values (
    current_setting('test.organization_a')::uuid,
    (select auth.uid()),
    'Event A',
    now() + interval '1 day',
    now() + interval '1 day 2 hours',
    'Asia/Kolkata',
    'draft'
  )
  returning id
)
select set_config('test.event_a', id::text, true) from inserted_event;

select set_config(
  'request.jwt.claim.sub',
  '00000000-0000-0000-0000-000000000003',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-000000000003","role":"authenticated"}',
  true
);
select public.create_organization('Organization B');
select set_config(
  'test.organization_b',
  (
    select id::text
    from public.organizations
    where created_by = (select auth.uid())
      and name = 'Organization B'
  ),
  true
);
select is(
  (select role from public.organization_members
   where organization_id = current_setting('test.organization_b')::uuid
     and user_id = (select auth.uid())),
  'owner',
  'the second organization has its own owner'
);

reset role;
insert into public.organization_members (organization_id, user_id, role)
values (
  current_setting('test.organization_a')::uuid,
  '00000000-0000-0000-0000-000000000002',
  'member'
);

set local role authenticated;
select set_config(
  'request.jwt.claim.sub',
  '00000000-0000-0000-0000-000000000002',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-000000000002","role":"authenticated"}',
  true
);

-- The Auth trigger created this row; remove it as the test administrator so
-- this assertion still exercises the user's own-profile INSERT policy.
reset role;
delete from public.profiles
where id = '00000000-0000-0000-0000-000000000002';
set local role authenticated;

select lives_ok(
  $$insert into public.profiles (id, display_name)
    values ((select auth.uid()), 'Member A')$$,
  'a user can create their own profile'
);
select is(
  (select count(*)::integer from public.profiles
   where id = (select auth.uid())),
  1,
  'a user can read their own profile'
);
select is(
  (select count(*)::integer from public.profiles
   where id = '00000000-0000-0000-0000-000000000001'),
  0,
  'a user cannot read another profile'
);
select throws_ok(
  $$insert into public.profiles (id, display_name)
    values ('00000000-0000-0000-0000-000000000003', 'Impersonated')$$,
  '42501'::char(5),
  null,
  'a user cannot create another user profile'
);

select is(
  (select count(*)::integer from public.organizations
   where id = current_setting('test.organization_a')::uuid),
  1,
  'a member can read their organization'
);
select is(
  (select count(*)::integer from public.events
   where id = current_setting('test.event_a')::uuid),
  1,
  'a member can read events in their organization'
);
select is(
  (select count(*)::integer from public.organizations
   where id = current_setting('test.organization_b')::uuid),
  0,
  'a member cannot read another organization'
);
update public.events set title = 'Member edit'
where id = current_setting('test.event_a')::uuid;
select is(
  (select title from public.events
   where id = current_setting('test.event_a')::uuid),
  'Event A',
  'a member cannot update an event'
);
select throws_ok(
  $$insert into public.events (
      organization_id, created_by, title, starts_at, ends_at, timezone
    ) values (
      current_setting('test.organization_a')::uuid,
      (select auth.uid()),
      'Member event',
      now() + interval '2 days',
      now() + interval '2 days 1 hour',
      'UTC'
    )$$,
  '42501'::char(5),
  null,
  'a member cannot create an event'
);
select throws_ok(
  $$insert into public.organization_members
      (organization_id, user_id, role)
    values (
      current_setting('test.organization_a')::uuid,
      (select auth.uid()),
      'owner'
    )$$,
  '42501'::char(5),
  null,
  'a member cannot assign themselves the owner role'
);

select set_config(
  'request.jwt.claim.sub',
  '00000000-0000-0000-0000-000000000001',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-000000000001","role":"authenticated"}',
  true
);

select is(
  (select count(*)::integer from public.organization_members
   where organization_id = current_setting('test.organization_a')::uuid),
  2,
  'the owner can read the organization membership list'
);
select lives_ok(
  $$update public.events set title = 'Owner edit', status = 'published'
    where id = current_setting('test.event_a')::uuid$$,
  'the owner can update an event in their organization'
);
select is(
  (select title from public.events
   where id = current_setting('test.event_a')::uuid),
  'Owner edit',
  'the owner update is persisted'
);
select lives_ok(
  $$update public.organizations set name = 'Organization A renamed'
    where id = current_setting('test.organization_a')::uuid$$,
  'the owner can rename their organization'
);
select is(
  (select name from public.organizations
   where id = current_setting('test.organization_a')::uuid),
  'Organization A renamed',
  'the owner organization update is persisted'
);
select throws_ok(
  $$delete from public.events
    where id = current_setting('test.event_a')::uuid$$,
  '42501'::char(5),
  null,
  'clients cannot hard-delete events'
);
select throws_ok(
  $$insert into public.organization_members
      (organization_id, user_id, role)
    values (
      current_setting('test.organization_a')::uuid,
      '00000000-0000-0000-0000-000000000003',
      'owner'
    )$$,
  '42501'::char(5),
  null,
  'the owner cannot assign roles through direct table writes'
);
select throws_ok(
  $$update public.organization_members set role = 'owner'
    where organization_id = current_setting('test.organization_a')::uuid
      and user_id = '00000000-0000-0000-0000-000000000002'$$,
  '42501'::char(5),
  null,
  'the owner cannot promote a member through direct table writes'
);
select throws_ok(
  $$insert into public.events (
      organization_id, created_by, title, starts_at, ends_at, timezone
    ) values (
      current_setting('test.organization_b')::uuid,
      (select auth.uid()),
      'Wrong organization event',
      now() + interval '2 days',
      now() + interval '2 days 1 hour',
      'UTC'
    )$$,
  '42501'::char(5),
  null,
  'the owner cannot create an event in another organization'
);
select throws_ok(
  $$update public.events
    set organization_id = current_setting('test.organization_b')::uuid
    where id = current_setting('test.event_a')::uuid$$,
  '42501'::char(5),
  null,
  'the owner cannot move an event to another organization'
);
select throws_ok(
  $$insert into public.events (
      organization_id, created_by, title, starts_at, ends_at, timezone
    ) values (
      current_setting('test.organization_a')::uuid,
      (select auth.uid()),
      'Invalid dates',
      now() + interval '2 days',
      now() + interval '2 days',
      'UTC'
    )$$,
  '23514'::char(5),
  null,
  'the database rejects an event whose end is not after its start'
);
select throws_ok(
  $$insert into public.events (
      organization_id, created_by, title, starts_at, ends_at, timezone
    ) values (
      current_setting('test.organization_a')::uuid,
      (select auth.uid()),
      '   ',
      now() + interval '2 days',
      now() + interval '2 days 1 hour',
      'UTC'
    )$$,
  '23514'::char(5),
  null,
  'event titles cannot contain only ordinary spaces'
);
select throws_ok(
  $$insert into public.events (
      organization_id, created_by, title, starts_at, ends_at, timezone
    ) values (
      current_setting('test.organization_a')::uuid,
      (select auth.uid()),
      'Valid title',
      now() + interval '2 days',
      now() + interval '2 days 1 hour',
      E'\t'
    )$$,
  '23514'::char(5),
  null,
  'event timezones cannot contain only tabs'
);
select is(
  (select count(*)::integer from public.organizations
   where id = current_setting('test.organization_b')::uuid),
  0,
  'the owner cannot read another organization'
);

select set_config(
  'request.jwt.claim.sub',
  '00000000-0000-0000-0000-000000000003',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-000000000003","role":"authenticated"}',
  true
);
select is(
  (select count(*)::integer from public.organizations
   where id = current_setting('test.organization_a')::uuid),
  0,
  'a different organization owner cannot read organization A'
);
select is(
  (select count(*)::integer from public.events
   where id = current_setting('test.event_a')::uuid),
  0,
  'a different organization owner cannot read event A'
);
update public.events set title = 'Cross-organization edit'
where id = current_setting('test.event_a')::uuid;
reset role;
select is(
  (select title from public.events
   where id = current_setting('test.event_a')::uuid),
  'Owner edit',
  'a different organization owner cannot update event A'
);
set local role authenticated;
select throws_ok(
  $$insert into public.events (
      organization_id, created_by, title, starts_at, ends_at, timezone
    ) values (
      current_setting('test.organization_a')::uuid,
      (select auth.uid()),
      'Cross-organization event',
      now() + interval '2 days',
      now() + interval '2 days 1 hour',
      'UTC'
    )$$,
  '42501'::char(5),
  null,
  'a different organization owner cannot create an event in A'
);

reset role;
set local role anon;
select throws_ok(
  $$select * from public.events$$,
  '42501'::char(5),
  null,
  'anonymous users cannot read private events'
);
select throws_ok(
  $$select public.create_organization('Anonymous organization')$$,
  '42501'::char(5),
  null,
  'anonymous users cannot create organizations'
);

reset role;
set local role authenticated;
select set_config(
  'request.jwt.claim.sub',
  '00000000-0000-0000-0000-000000000001',
  true
);
select set_config(
  'request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-000000000001","role":"authenticated"}',
  true
);
select throws_ok(
  $$select public.create_organization('   ')$$,
  '22023'::char(5),
  null,
  'organization names cannot be blank'
);
select throws_ok(
  $$select public.create_organization(E'\t')$$,
  '22023'::char(5),
  null,
  'organization names cannot contain only tabs'
);
reset role;
select throws_ok(
  $$insert into public.organizations (name, created_by)
    values ('   ', '00000000-0000-0000-0000-000000000001')$$,
  '23514'::char(5),
  null,
  'the organization table rejects names containing only ordinary spaces'
);
select throws_ok(
  $$insert into public.organizations (name, created_by)
    values (E'\t', '00000000-0000-0000-0000-000000000001')$$,
  '23514'::char(5),
  null,
  'the organization table rejects names containing only tabs'
);
select is(
  (select count(*)::integer from public.organizations
   where name = ''),
  0,
  'a rejected organization creation leaves no organization row'
);

select * from finish();
rollback;
