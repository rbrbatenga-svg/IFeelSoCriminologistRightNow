-- =====================================================================
--  IFeelSoCriminologistRightNow — Supabase setup
--  Run this whole file ONCE in Supabase → SQL Editor → New query → Run.
--  Safe to re-run: it skips anything that already exists and only seeds
--  the starting content when the library is still empty.
-- =====================================================================

-- ---------- 1. TABLES ----------------------------------------------------

-- Who may edit the site. 'owner' = can also add/remove collaborators.
create table if not exists public.admins (
  email      text primary key check (email = lower(email)),
  role       text not null default 'admin' check (role in ('owner','admin')),
  added_by   text,
  created_at timestamptz not null default now()
);

-- One row of editable site text (title, tagline, footer…)
create table if not exists public.site_settings (
  id          int primary key default 1 check (id = 1),
  site_title  text not null default 'IFeelSoCriminologistRightNow',
  tagline     text default 'Criminology study library — BS Criminology to Masteral',
  author      text default 'By Rex Belli R. Batenga, RCrim',
  footer_note text default '',
  updated_at  timestamptz not null default now()
);

-- Programs: Bachelor (BSCrim), Masteral (MSCJ), …
create table if not exists public.programs (
  id          uuid primary key default gen_random_uuid(),
  slug        text unique not null,
  title       text not null,
  subtitle    text default '',
  description text default '',
  sort        int  not null default 0,
  created_at  timestamptz not null default now()
);

-- Subjects / areas inside a program (grouped by group_label, e.g. "1st Year")
create table if not exists public.subjects (
  id          uuid primary key default gen_random_uuid(),
  program_id  uuid not null references public.programs(id) on delete cascade,
  code        text default '',
  title       text not null,
  description text default '',
  group_label text default '',
  sort        int  not null default 0,
  created_at  timestamptz not null default now()
);

-- Topics inside a subject (numbering on the site follows `sort`)
create table if not exists public.topics (
  id          uuid primary key default gen_random_uuid(),
  subject_id  uuid not null references public.subjects(id) on delete cascade,
  title       text not null,
  description text default '',
  sort        int  not null default 0,
  created_at  timestamptz not null default now()
);

-- Files & links. topic_id empty = belongs to the whole subject.
create table if not exists public.materials (
  id           uuid primary key default gen_random_uuid(),
  subject_id   uuid not null references public.subjects(id) on delete cascade,
  topic_id     uuid references public.topics(id) on delete cascade,
  kind         text not null default 'file' check (kind in ('pdf','video','image','file','link')),
  title        text not null,
  url          text,            -- for links (YouTube, Google Drive, …)
  storage_path text,            -- for uploaded files (inside the 'library' bucket)
  size_bytes   bigint not null default 0,
  mime         text default '',
  sort         int  not null default 0,
  created_by   text default (auth.jwt() ->> 'email'),
  created_at   timestamptz not null default now()
);

create index if not exists subjects_program_idx on public.subjects(program_id);
create index if not exists topics_subject_idx   on public.topics(subject_id);
create index if not exists materials_subject_idx on public.materials(subject_id);
create index if not exists materials_topic_idx   on public.materials(topic_id);

-- ---------- 2. ADMIN CHECK FUNCTIONS -------------------------------------
-- A person counts as admin only if they are signed in, their e-mail is
-- CONFIRMED (Google sign-in or a clicked e-mail link), and that e-mail is
-- listed in public.admins.

create or replace function public.my_role()
returns text
language sql stable security definer
set search_path = public, auth
as $$
  select a.role
  from public.admins a
  join auth.users u on lower(u.email) = a.email
  where u.id = auth.uid()
    and u.email_confirmed_at is not null
  limit 1
$$;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select public.my_role() is not null $$;

create or replace function public.is_owner()
returns boolean language sql stable security definer set search_path = public
as $$ select coalesce(public.my_role() = 'owner', false) $$;

grant execute on function public.my_role()  to anon, authenticated;
grant execute on function public.is_admin() to anon, authenticated;
grant execute on function public.is_owner() to anon, authenticated;

-- ---------- 3. ROW LEVEL SECURITY ----------------------------------------
alter table public.admins        enable row level security;
alter table public.site_settings enable row level security;
alter table public.programs      enable row level security;
alter table public.subjects      enable row level security;
alter table public.topics        enable row level security;
alter table public.materials     enable row level security;

do $$
declare t text;
begin
  -- Everyone can READ the library; only admins can WRITE.
  foreach t in array array['site_settings','programs','subjects','topics','materials'] loop
    execute format('drop policy if exists "public read" on public.%I', t);
    execute format('create policy "public read" on public.%I for select using (true)', t);
    execute format('drop policy if exists "admin insert" on public.%I', t);
    execute format('create policy "admin insert" on public.%I for insert to authenticated with check (public.is_admin())', t);
    execute format('drop policy if exists "admin update" on public.%I', t);
    execute format('create policy "admin update" on public.%I for update to authenticated using (public.is_admin()) with check (public.is_admin())', t);
    execute format('drop policy if exists "admin delete" on public.%I', t);
    execute format('create policy "admin delete" on public.%I for delete to authenticated using (public.is_admin())', t);
  end loop;
end $$;

-- Admin list: admins can see it; only owners can add/change; owners can
-- remove collaborators (owner rows can only be removed here in SQL).
drop policy if exists "admins read"   on public.admins;
drop policy if exists "owners add"    on public.admins;
drop policy if exists "owners change" on public.admins;
drop policy if exists "owners remove" on public.admins;
create policy "admins read"   on public.admins for select to authenticated using (public.is_admin());
create policy "owners add"    on public.admins for insert to authenticated with check (public.is_owner());
create policy "owners change" on public.admins for update to authenticated using (public.is_owner() and role = 'admin') with check (public.is_owner());
create policy "owners remove" on public.admins for delete to authenticated using (public.is_owner() and role = 'admin');

-- ---------- 4. FILE STORAGE (bucket "library") ---------------------------
-- Public bucket = anyone with the link can view/download the file.
-- 52428800 bytes = 50 MB, the most the Supabase Free plan allows per file.
insert into storage.buckets (id, name, public, file_size_limit)
values ('library', 'library', true, 52428800)
on conflict (id) do update set public = true;

drop policy if exists "library read"          on storage.objects;
drop policy if exists "library admin upload"  on storage.objects;
drop policy if exists "library admin update"  on storage.objects;
drop policy if exists "library admin delete"  on storage.objects;
create policy "library read"         on storage.objects for select using (bucket_id = 'library');
create policy "library admin upload" on storage.objects for insert to authenticated with check (bucket_id = 'library' and public.is_admin());
create policy "library admin update" on storage.objects for update to authenticated using (bucket_id = 'library' and public.is_admin());
create policy "library admin delete" on storage.objects for delete to authenticated using (bucket_id = 'library' and public.is_admin());

-- ---------- 5. YOUR ADMINS -----------------------------------------------
insert into public.admins (email, role, added_by) values
  ('rbrbatenga@gmail.com',       'owner', 'setup'),
  ('rex.batenga@jmc.edu.ph',     'owner', 'setup'),
  ('rexbelli.dev@gmail.com',     'owner', 'setup')
on conflict (email) do nothing;

insert into public.site_settings (id) values (1) on conflict (id) do nothing;

-- ---------- 6. STARTING CONTENT (only if the library is empty) -----------
do $$
declare
  p_bach uuid; p_mast uuid; s_atcc uuid; i int;
  topic_list text[] := array[
      'Biosocial Theory of Crime Causation',
      'General Strain Theory (Robert Agnew)',
      'Social Learning Theory (Ronald Akers)',
      'Self-Control Theory (Gottfredson and Hirschi)',
      'Life-Course Theory of Crime (Sampson and Laub)',
      'Developmental Theory of Crime',
      'Routine Activity Theory (Cohen and Felson)',
      'Rational Choice Theory',
      'Integrated Theory of Crime Causation',
      'Labeling Theory and Criminal Behavior',
      'Social Disorganization Theory',
      'Control Theory and Social Bond Theory (Travis Hirschi)',
      'Differential Association Theory (Edwin Sutherland)',
      'Conflict Theory and Crime',
      'Critical Criminology and Crime Causation',
      'Feminist Theory of Crime',
      'Psychological Theories of Crime Causation',
      'Biological and Genetic Theories of Crime',
      'Environmental Criminology',
      'Cultural Deviance Theory',
      'Anomie Theory and Institutional Anomie Theory',
      'Situational Action Theory',
      'Crime Pattern Theory',
      'Social Process Theory',
      'Contemporary Integrated Criminological Theories',
      'Artificial Intelligence and Predictive Crime Models',
      'Digital Criminology and Cybercrime',
      'Social Media Influence on Criminal Behavior',
      'Big Data and Crime Prediction',
      'Climate Change and Crime: An Emerging Criminological Perspective',
      'Postmodern Perspectives on Crime',
      'Green Criminology and Environmental Crime',
      'Convict Criminology',
      'Queer Criminology',
      'Peacemaking Criminology'
  ];
begin
  if exists (select 1 from public.programs) then
    raise notice 'Programs already exist — skipping starting content.';
    return;
  end if;

  insert into public.programs (slug, title, subtitle, description, sort)
  values ('bachelor', 'Bachelor of Science in Criminology', 'BSCrim · 1st–4th Year',
          'All lessons tackled on the way to becoming a Registered Criminologist — organized by the six board exam areas.', 0)
  returning id into p_bach;

  insert into public.programs (slug, title, subtitle, description, sort)
  values ('masteral', 'Masteral', 'MSCJ · Graduate Studies',
          'Graduate-level reports, lecture videos and readings.', 1)
  returning id into p_mast;

  -- Bachelor: the six board exam areas (upload the review books into each)
  insert into public.subjects (program_id, code, title, group_label, sort) values
    (p_bach, 'CLJ',  'Criminal Law & Jurisprudence',     'Board Exam Areas', 0),
    (p_bach, 'LEA',  'Law Enforcement Administration',   'Board Exam Areas', 1),
    (p_bach, 'CDI',  'Crime Detection & Investigation',  'Board Exam Areas', 2),
    (p_bach, 'FS',   'Forensic Science',                 'Board Exam Areas', 3),
    (p_bach, 'CA',   'Correctional Administration',      'Board Exam Areas', 4),
    (p_bach, 'CRIM', 'Criminology',                      'Board Exam Areas', 5);

  -- Masteral 1st Year
  insert into public.subjects (program_id, title, group_label, sort)
  values (p_mast, 'Advanced Theories of Crime Causation', '1st Year', 0)
  returning id into s_atcc;
  insert into public.subjects (program_id, title, group_label, sort) values
    (p_mast, 'Advanced Victimology and Restorative Justice System', '1st Year', 1),
    (p_mast, 'Sociology of Deviance and Social Control',            '1st Year', 2);

  for i in 1 .. array_length(topic_list, 1) loop
    insert into public.topics (subject_id, title, sort) values (s_atcc, topic_list[i], i - 1);
  end loop;
end $$;

-- Done! Check: select * from public.programs;  select count(*) from public.topics;
