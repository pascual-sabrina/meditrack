-- ============================================================
-- DROP EXISTING TABLES (clean slate)
-- ============================================================
drop table if exists medicine_logs cascade;
drop table if exists medicines cascade;
drop table if exists guardian_connections cascade;
drop table if exists sos_alerts cascade;
drop table if exists users cascade;

-- ============================================================
-- 1. USERS
-- ============================================================
create table users (
  id                      uuid primary key default gen_random_uuid(),
  first_name              text not null,
  last_name               text not null,
  email                   text not null,
  password                text not null,
  dob                     text,
  gender                  text,
  role                    text not null,
  phone                   text,
  weight                  text,
  height                  text,
  blood_type              text,
  allergies               text,
  emergency_name          text,
  emergency_relationship  text,
  emergency_phone         text,
  photo_url               text,
  created_at              timestamptz default now(),
  unique (email, role)
);

-- ============================================================
-- 2. MEDICINES
-- NOTE: user_email is plain text — no FK to users
--       because users has no single-column unique on email
-- ============================================================
create table medicines (
  id                    text primary key,
  name                  text not null,
  dosage                text,
  frequency             text,
  time                  text,
  start_date            text,
  end_date              text,
  notes                 text,
  type                  text,
  category              text,
  is_active             boolean default true,
  completed_at          timestamptz,
  user_email            text,
  is_taken_from_device  boolean default false,
  image_url             text,
  pill_count            integer default 0,
  created_at            timestamptz default now()
);

-- ============================================================
-- 3. MEDICINE LOGS
-- NOTE: same — no FK, plain text columns
-- ============================================================
create table medicine_logs (
  id              uuid primary key default gen_random_uuid(),
  medicine_id     text,
  medicine_name   text,
  dosage          text,
  taken_at        timestamptz,
  date            text,
  user_email      text,
  status          text default 'taken',
  created_at      timestamptz default now()
);

-- ============================================================
-- 4. GUARDIAN CONNECTIONS
-- ============================================================
create table guardian_connections (
  id              uuid primary key default gen_random_uuid(),
  patient_email   text not null,
  patient_name    text,
  guardian_email  text not null,
  guardian_name   text,
  status          text default 'accepted',
  can_edit_medications boolean default false,
  created_at      timestamptz default now(),
  unique (patient_email, guardian_email)
);

-- ============================================================
-- 5. SOS ALERTS
-- ============================================================
create table sos_alerts (
  id              uuid primary key default gen_random_uuid(),
  patient_email   text not null,
  patient_name    text,
  message         text,
  sent_at         timestamptz default now()
);

-- ============================================================
-- 6. MEDICATION ACCESS REQUESTS
-- Patient sends a request to a guardian to allow medication editing
-- ============================================================
create table medication_access_requests (
  id              uuid primary key default gen_random_uuid(),
  patient_email   text not null,
  patient_name    text,
  guardian_email  text not null,
  status          text default 'pending', -- 'pending' | 'accepted' | 'declined'
  created_at      timestamptz default now(),
  responded_at    timestamptz,
  unique (patient_email, guardian_email)
);

-- ============================================================
-- INDEXES
-- ============================================================
create index on medicines (user_email);
create index on medicine_logs (user_email);
create index on medicine_logs (date);
create index on guardian_connections (patient_email);
create index on guardian_connections (guardian_email);
create index on sos_alerts (patient_email);
create index on medication_access_requests (guardian_email);
create index on medication_access_requests (patient_email);

-- ============================================================
-- ROW LEVEL SECURITY
-- App uses custom auth (not Supabase Auth), anon key only.
-- All filtering is done in the app by user_email.
-- ============================================================
alter table users                enable row level security;
alter table medicines            enable row level security;
alter table medicine_logs        enable row level security;
alter table guardian_connections enable row level security;
alter table sos_alerts           enable row level security;
alter table medication_access_requests enable row level security;

create policy "anon_all" on users                for all to anon using (true) with check (true);
create policy "anon_all" on medicines            for all to anon using (true) with check (true);
create policy "anon_all" on medicine_logs        for all to anon using (true) with check (true);
create policy "anon_all" on guardian_connections for all to anon using (true) with check (true);
create policy "anon_all" on sos_alerts           for all to anon using (true) with check (true);
create policy "anon_all" on medication_access_requests for all to anon using (true) with check (true);

-- ============================================================
-- STORAGE BUCKETS
-- ============================================================
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('medicine_images', 'medicine_images', true)
on conflict (id) do nothing;

drop policy if exists "Storage anon all" on storage.objects;

create policy "Storage anon all"
on storage.objects for all
to anon
using (true)
with check (true);
