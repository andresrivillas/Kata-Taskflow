# TaskFlow

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Riverpod](https://img.shields.io/badge/State-Riverpod-42A5F5?style=for-the-badge)
![Supabase](https://img.shields.io/badge/Backend-Supabase-3FCF8E?style=for-the-badge&logo=supabase&logoColor=white)

TaskFlow is a Flutter productivity app for planning tasks, tracking progress,
and keeping work available offline. It uses Hive for local-first persistence and
Supabase for authenticated cloud sync.

The app is designed around a simple promise: create a task now, keep it locally,
and sync it to the right user account when Supabase is available.

---

## Highlights

| Area | What TaskFlow Does |
| --- | --- |
| Task Management | Create, edit, complete, delete, search, and filter tasks. |
| Local-First Storage | Saves tasks immediately in Hive before attempting cloud sync. |
| User Ownership | Stores `user_id` locally and remotely so tasks belong to the creator. |
| Cloud Sync | Uses Supabase Auth, Postgres, and RLS-protected task rows. |
| Dashboard | Shows completion progress, category breakdowns, and recent tasks. |
| Preferences | Supports theme and notification preference settings. |

---

## Tech Stack

- **Flutter + Dart** for the mobile app.
- **Riverpod** for state management.
- **Hive** for local task storage.
- **Supabase Auth** for cloud identity.
- **Supabase Postgres** for cloud task storage.
- **Row Level Security** to isolate each user's task rows.
- **Mocktail + Flutter Test** for unit coverage.

---

## Project Structure

```text
lib/
  core/
    errors/                  Shared failure types
    network/                 Supabase config and client manager
    widgets/                 Reusable UI components
    theme.dart               App design system

  features/
    auth/                    Supabase login, registration, and sessions
    profile_settings/        Theme, notification preference, cloud settings
    tasks/                   Task CRUD, local cache, remote sync, dashboard

test/
  taskflow_unit_test.dart    Model and notifier tests
```

---

## Architecture

```mermaid
flowchart LR
  UI[Flutter Screens] --> Notifiers[Riverpod Notifiers]
  Notifiers --> Repositories[Domain Repositories]
  Repositories --> Local[Hive Local Data Source]
  Repositories --> Remote[Supabase Remote Data Source]
  Remote --> Auth[Supabase Auth]
  Remote --> DB[(Postgres Tasks Table)]
```

TaskFlow follows a practical clean architecture shape:

- **Presentation**: screens, widgets, providers, and UI state.
- **Domain**: task and user models plus repository contracts.
- **Data**: Hive cache, Supabase API calls, and repository implementations.

---

## Getting Started

### Requirements

- Flutter stable SDK
- Dart SDK
- Android Studio or Xcode for mobile builds
- A Supabase project if you want cloud sync

### Install

```bash
flutter pub get
```

### Run

```bash
flutter run
```

### Test

```bash
flutter test
```

### Analyze

```bash
flutter analyze --no-fatal-infos
```

The project currently has existing info-level lints for style and deprecations,
so `--no-fatal-infos` is the useful signal for errors and warnings.

---

## Supabase Setup

Configure the project URL and publishable key in:

```text
.env
```

Use a **publishable** or legacy **anon** key in client apps. Never use a
`sb_secret_...` key in Flutter.

The login screen shows whether the `.env` values passed the Supabase Auth health
check before enabling sign in.

### Tasks Table

Run this SQL in the Supabase SQL editor:

```sql
create table public.tasks (
  id text not null primary key,
  title text not null,
  description text null default '',
  due_date timestamp with time zone not null,
  category text not null default 'Others',
  priority text not null default 'medium',
  is_completed boolean not null default false,
  user_id uuid not null references auth.users(id) on delete cascade
);

alter table public.tasks enable row level security;

create policy "Allow users to select their own tasks"
  on public.tasks for select
  using (auth.uid() = user_id);

create policy "Allow users to insert their own tasks"
  on public.tasks for insert
  with check (auth.uid() = user_id);

create policy "Allow users to update their own tasks"
  on public.tasks for update
  using (auth.uid() = user_id);

create policy "Allow users to delete their own tasks"
  on public.tasks for delete
  using (auth.uid() = user_id);
```

### Why RLS Matters

Every task row includes `user_id`. The app writes that value from the current
Supabase authenticated user, and the policies above ensure users can only read
or mutate their own rows.

---

## Local-First Sync

TaskFlow writes to Hive first, then attempts Supabase sync.

| Action | Local Behavior | Remote Behavior |
| --- | --- | --- |
| Create | Saves task as `pendingCreate`. | Upserts row with current `user_id`. |
| Update | Saves task as `pendingUpdate`. | Upserts row if authenticated. |
| Delete | Hides task as `pendingDelete`. | Deletes row if authenticated. |
| Sync | Reads pending local work. | Pushes changes, then pulls fresh rows. |

If Supabase is unavailable, tasks remain local and pending until the next sync.

---

## Authentication Notes

TaskFlow uses Supabase Auth for login, registration, and sessions. Users must
log in with a real Supabase account because the database policies use
`auth.uid()`.

If tasks are not appearing online, check:

- The user is logged in through Supabase Auth.
- The `tasks` table exists in the `public` schema.
- RLS is enabled and policies match the SQL above.
- The row has a `user_id` equal to the authenticated user's id.

---

## Notifications

The app currently stores a notification preference in settings, but OS-level
notification scheduling is not wired yet.

Recommended next step:

- Add `flutter_local_notifications`.
- Request Android/iOS notification permissions.
- Schedule task reminders from task create/update flows.
- Cancel reminders when tasks are completed or deleted.

---

## Quality Checks

```bash
flutter test
flutter analyze --no-fatal-infos
```

Current test coverage includes:

- Task JSON serialization and deserialization.
- `user_id` ownership preservation.
- Overdue task calculation.
- Task notifier behavior with mocked repositories.

---

## Roadmap

- Local scheduled notifications for due dates.
- A migration path for older local tasks without `user_id`.
- Better sync conflict visibility.
- Optional task tags and recurring tasks.
- More repository-level tests for offline sync states.

---

## License

This project is currently private coursework/demo code. Add a license before
publishing it publicly.
