-- Device tokens registered by installed apps for APNs delivery
create table if not exists public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  apns_token text not null unique,
  user_id uuid references auth.users on delete cascade,
  device_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists device_tokens_user_id_idx on public.device_tokens(user_id);

-- Announcements posted by admins that fan out as pushes
create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  created_at timestamptz not null default now()
);

create index if not exists announcements_created_at_idx on public.announcements(created_at desc);

alter table public.device_tokens enable row level security;
alter table public.announcements enable row level security;

-- Anyone (anon or authenticated) can register their token
create policy "anyone can register a device token"
  on public.device_tokens for insert
  to anon, authenticated
  with check (true);

create policy "anyone can refresh their device token"
  on public.device_tokens for update
  to anon, authenticated
  using (true)
  with check (true);

-- Public read of announcements so the in-app feed works for everyone
create policy "anyone reads announcements"
  on public.announcements for select
  to anon, authenticated
  using (true);
