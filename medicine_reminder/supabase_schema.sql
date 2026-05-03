-- ============================================================
-- MediTrack — Full Supabase Schema
-- Run this in Supabase SQL Editor (Dashboard → SQL Editor)
-- ============================================================

-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- ============================================================
-- 1. USERS
-- ============================================================
create table if not exists public.users (
  id                    uuid default uuid_generate_v4() primary key,
  first_name            text not null default '',
  last_name             text not null default '',
  email                 text not null,
  password              text not null default '',
  dob                   text not null default '',
  gender                text not null default '',
  role                  text not null check (role in ('Patient','Guardian','Family')),
  phone                 text not null default '',

  -- Health info
  weight                text default '',
  height                text default '',
  blood_type            text default '',
  allergies             text default '',
  medical_conditions    text default '',

  -- Emergency contact
  emergency_name         text default '',
  emergency_relationship text default '',
  emergency_phone        text default '',

  -- Profile photo
  photo_url             text default '',

  created_at            timestamptz default now(),

  unique (email, role)
);

-- ============================================================
-- 2. MEDICINES
-- ============================================================
create table if not exists public.medicines (
  id                    text primary key,
  name                  text not null default '',
  dosage                text not null default '',
  frequency             text not null default '',
  time                  text not null default '',
  start_date            text not null default '',
  end_date              text default null,
  notes                 text default '',
  type                  text default '',
  category              text default '',
  is_active             boolean not null default true,
  completed_at          text default null,
  user_email            text default null references public.users(email) on delete cascade,
  is_taken_from_device  boolean not null default false,
  image_url             text default null,
  pill_count            integer not null default 0,
  color                 bigint not null default 4280391411,
  icon_codepoint        integer not null default 983880,
  created_at            timestamptz default now()
);

create index if not exists medicines_user_email_idx on public.medicines(user_email);

-- ============================================================
-- 3. MEDICINE LOGS
-- ============================================================
create table if not exists public.medicine_logs (
  id            uuid default uuid_generate_v4() primary key,
  medicine_id   text not null,
  medicine_name text not null default '',
  dosage        text not null default '',
  taken_at      timestamptz not null default now(),
  date          text not null default '',   -- 'YYYY-MM-DD'
  user_email    text not null,
  status        text not null default 'taken'
);

create index if not exists medicine_logs_user_email_idx on public.medicine_logs(user_email);
create index if not exists medicine_logs_date_idx       on public.medicine_logs(date);

-- ============================================================
-- 4. GUARDIAN CONNECTIONS
-- ============================================================
create table if not exists public.guardian_connections (
  id                   uuid default uuid_generate_v4() primary key,
  patient_email        text not null,
  patient_name         text not null default '',
  guardian_email       text not null,
  guardian_name        text not null default '',
  status               text not null default 'accepted'
                         check (status in ('pending','accepted','declined')),
  can_edit_medications boolean not null default false,
  created_at           timestamptz default now(),

  unique (patient_email, guardian_email)
);

create index if not exists gc_patient_idx  on public.guardian_connections(patient_email);
create index if not exists gc_guardian_idx on public.guardian_connections(guardian_email);

-- ============================================================
-- 5. GUARDIAN REMINDERS
-- ============================================================
create table if not exists public.guardian_reminders (
  id             uuid default uuid_generate_v4() primary key,
  patient_email  text not null,
  guardian_name  text not null default '',
  medicine_name  text not null default '',
  message        text not null default '',
  shown          boolean not null default false,
  created_at     timestamptz default now()
);

create index if not exists gr_patient_idx on public.guardian_reminders(patient_email);

-- ============================================================
-- 6. SOS ALERTS
-- ============================================================
create table if not exists public.sos_alerts (
  id             uuid default uuid_generate_v4() primary key,
  patient_email  text not null,
  patient_name   text not null default '',
  message        text not null default '',
  sent_at        timestamptz not null default now()
);

create index if not exists sos_patient_idx on public.sos_alerts(patient_email);

-- ============================================================
-- 7. PATIENT ALARM ACTIONS
-- ============================================================
create table if not exists public.patient_alarm_actions (
  id             uuid default uuid_generate_v4() primary key,
  patient_email  text not null,
  patient_name   text not null default '',
  medicine_name  text not null default '',
  action         text not null default '',   -- 'taken', 'snoozed', 'dismissed'
  detail         text not null default '',
  acted_at       timestamptz not null default now()
);

create index if not exists paa_patient_idx on public.patient_alarm_actions(patient_email);

-- ============================================================
-- 8. MEDICATION ACCESS REQUESTS
-- ============================================================
create table if not exists public.medication_access_requests (
  id              uuid default uuid_generate_v4() primary key,
  patient_email   text not null,
  patient_name    text not null default '',
  guardian_email  text not null,
  status          text not null default 'pending'
                    check (status in ('pending','accepted','declined')),
  responded_at    timestamptz default null,
  created_at      timestamptz default now(),

  unique (patient_email, guardian_email)
);

create index if not exists mar_guardian_idx on public.medication_access_requests(guardian_email);

-- ============================================================
-- 9. STORAGE BUCKET — avatars
-- ============================================================
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('medicine_images', 'medicine_images', true)
on conflict (id) do nothing;

-- ============================================================
-- 10. ROW LEVEL SECURITY (RLS)
-- ============================================================

-- Enable RLS on all tables
alter table public.users                     enable row level security;
alter table public.medicines                 enable row level security;
alter table public.medicine_logs             enable row level security;
alter table public.guardian_connections      enable row level security;
alter table public.guardian_reminders        enable row level security;
alter table public.sos_alerts                enable row level security;
alter table public.patient_alarm_actions     enable row level security;
alter table public.medication_access_requests enable row level security;

-- ── users ────────────────────────────────────────────────────
-- Allow anyone to read/write (app uses email+password auth, not Supabase Auth)
create policy "users_all" on public.users
  for all using (true) with check (true);

-- ── medicines ────────────────────────────────────────────────
create policy "medicines_all" on public.medicines
  for all using (true) with check (true);

-- ── medicine_logs ────────────────────────────────────────────
create policy "medicine_logs_all" on public.medicine_logs
  for all using (true) with check (true);

-- ── guardian_connections ─────────────────────────────────────
create policy "guardian_connections_all" on public.guardian_connections
  for all using (true) with check (true);

-- ── guardian_reminders ───────────────────────────────────────
create policy "guardian_reminders_all" on public.guardian_reminders
  for all using (true) with check (true);

-- ── sos_alerts ───────────────────────────────────────────────
create policy "sos_alerts_all" on public.sos_alerts
  for all using (true) with check (true);

-- ── patient_alarm_actions ────────────────────────────────────
create policy "patient_alarm_actions_all" on public.patient_alarm_actions
  for all using (true) with check (true);

-- ── medication_access_requests ───────────────────────────────
create policy "medication_access_requests_all" on public.medication_access_requests
  for all using (true) with check (true);

-- ============================================================
-- 11. STORAGE POLICIES — avatars bucket
-- ============================================================
create policy "avatars_public_read" on storage.objects
  for select using (bucket_id = 'avatars');

create policy "avatars_upload" on storage.objects
  for insert with check (bucket_id = 'avatars');

create policy "avatars_update" on storage.objects
  for update using (bucket_id = 'avatars');

create policy "avatars_delete" on storage.objects
  for delete using (bucket_id = 'avatars');

-- ── medicine_images bucket ───────────────────────────────────
create policy "medicine_images_public_read" on storage.objects
  for select using (bucket_id = 'medicine_images');

create policy "medicine_images_upload" on storage.objects
  for insert with check (bucket_id = 'medicine_images');

create policy "medicine_images_update" on storage.objects
  for update using (bucket_id = 'medicine_images');

create policy "medicine_images_delete" on storage.objects
  for delete using (bucket_id = 'medicine_images');

-- ============================================================
-- DONE
-- ============================================================
