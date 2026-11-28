# Rx Events: Supabase and Android setup

This document describes the local setup expected by the Flutter client. No Supabase project is created or configured by this change.

## Flutter configuration

The app reads these compile-time values from `lib/core/supabase/supabase_runtime.dart`:

- `SUPABASE_URL`: the project API URL.
- `SUPABASE_PUBLISHABLE_KEY`: the public publishable key (or legacy anon key) for that project.
- `SUPABASE_AUTH_REDIRECT_URL`: optional; defaults to `com.rxevents://auth-callback`.

Do not put a `service_role`, `sb_secret_`, database password, or any other server credential in Flutter, a Dart define, an Android resource, or source control. The client refuses known service-role key formats, but this check is an extra guard. Use the dashboard's publishable key when available; the legacy `anon` key is also a public client key.

Keep development and production values outside tracked files. Pass the values to the build/run command in a local shell or your IDE's private run configuration. Example shape, with placeholders only:

```sh
flutter run -d YOUR_ANDROID_DEVICE \
  --dart-define=SUPABASE_URL=YOUR_SUPABASE_URL \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

For an unconfigured or syntactically invalid build, Rx Events displays a setup screen instead of attempting backend calls. The client accepts a current `sb_publishable_` key or a legacy JWT key whose role is `anon`, and refuses known server-only key formats. This validation cannot prove that a key belongs to the URL or that the server is reachable; those are checked when an Auth or data request is made.

## Running on a physical Android phone against local Supabase

Use the Ubuntu computer's LAN IPv4 address in `SUPABASE_URL`, for example `http://192.168.1.20:54321`. Do not use `localhost` or `127.0.0.1`: on a phone those addresses refer to the phone itself. `10.0.2.2` is for the Android emulator, not a physical device.

The phone and computer must be on a network that allows the phone to reach the computer on TCP port `54321`. The local Supabase API must be published on a host interface reachable from the LAN, and Ubuntu's firewall must permit that connection. The debug-only Android manifest allows cleartext HTTP for local development; this setting is not merged into release builds. Use HTTPS for a remotely hosted project and do not enable cleartext for production.

Find the phone's Flutter device id with `flutter devices`, then run from the project root, replacing each placeholder with the local value:

```sh
flutter run -d DEVICE_ID \
  --dart-define=SUPABASE_URL=http://UBUNTU_LAN_IPV4:54321 \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=LOCAL_PUBLISHABLE_OR_ANON_KEY \
  --dart-define=SUPABASE_AUTH_REDIRECT_URL=com.rxevents://auth-callback
```

Use only the local project's publishable key, or its legacy `anon` key. Do not copy the `service_role` key printed by some local status commands. Keep the auth redirect value aligned with both the Android intent filter and the local Supabase Auth allow-list.

## Supabase dashboard actions

When the project is ready to be created:

1. Create a free Supabase project and choose a region close to the expected organizers and attendees. Region selection affects latency and is difficult to change later.
2. In **Authentication → Providers**, enable Email and choose whether email confirmation is required for the MVP.
3. In **Authentication → URL Configuration**, add `com.rxevents://auth-callback` to the redirect allow-list. The same redirect is declared in `supabase/config.toml` for local Auth.
4. Copy the project's URL and publishable key into the Android run configuration. Never copy the `service_role` key into the app.
5. Apply and validate the migrations locally first. Only after review should a separate, explicitly approved operation apply them to the remote project.

Android declares an intent filter for scheme `com.rxevents` and host `auth-callback` in `android/app/src/main/AndroidManifest.xml`. Verify both password-reset and email-confirmation links on a real device after the dashboard allow-list is set.

## Local database validation

The CLI uses PostgreSQL 15 (`supabase/config.toml`) and does not run seed data automatically. The current project status reports that the local Supabase stack is operational on PostgreSQL 15.20 and both migrations are applied. A working Docker Engine or compatible runtime is required by the normal local stack. To intentionally rebuild the local database and repeat SQL validation, run from the repository root:

```sh
supabase --version
supabase start
supabase db reset
supabase test db
```

`supabase db reset` rebuilds the local Supabase database from the repository migrations and removes its current local data. It does not apply anything remotely. The database tests include the original core security tests and the reservation/attendee/staff RLS tests. Review their output; passing static inspection is not a substitute for PostgreSQL execution.

After local migration and SQL validation, the planned Flutter checks are:

```sh
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run -d YOUR_ANDROID_DEVICE \
  --dart-define=SUPABASE_URL=YOUR_SUPABASE_URL \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

The project owner reports 72 passing SQL assertions from the prior database validation. After this Android configuration change, the full Flutter suite passed (33 tests) and `flutter analyze` found no issues. SQL tests were not rerun. These checks do not validate phone-to-host network reachability or Android Auth deep links. Validate those on the connected phone after launching with the LAN URL. For an emulator, use `http://10.0.2.2:54321`; for a physical device, use the Ubuntu computer's LAN IPv4 address as shown above. Use the selected project's URL and publishable key for a separately configured production build.

## Data model and access rules

The initial migration defines `profiles`, `organizations`, `organization_members`, and `events`. The additive MVP migration adds:

- `event_reservations`, linked to `events`, with guest contact details, seat quantity, status, creator, and timestamps.
- `reservation_attendees`, linked to reservations, with optional contact details and check-in time. An attendee email cannot be duplicated in the same reservation.
- `organization_staff_contacts`, linked to organizations. These are contact records only and do not create Supabase Auth users or grant access.

Reservation and attendee records are visible to organization owners through RLS. Members and other organizations cannot read or change them. Staff contacts are owner-only. Reservation transitions are constrained to pending → confirmed/rejected/cancelled and confirmed → cancelled; event capacity is checked by database triggers. Attendees cannot be checked in before their reservation is confirmed.

Both image buckets are private. Event images use organization/event-prefixed paths, and avatar images use user-prefixed paths. Storage RLS authorizes reads and writes using the current authenticated identity and organization membership.

## Current MVP boundaries

- There is no public guest booking page or unauthenticated reservation endpoint yet. An organizer can record a reservation manually, review it, confirm/reject it, and manage its attendees. A guest-facing booking flow needs a separately reviewed public API/RLS design.
- Employees are stored as non-account contacts. Invitations, Auth-backed organization members, event assignments, and granular staff permissions are not implemented.
- Online payments and payment records are disabled.
- Push/server notifications, localization beyond English, data export, and support messaging are not configured.
- Multiple memberships can be returned by the repository, but the interface currently chooses a membership automatically and does not offer an organization switcher.
- SQL test results above reflect the prior project baseline; Flutter analysis and tests are current for this configuration change. The local-phone connection and Auth deep links still require validation on a physical Android device.
