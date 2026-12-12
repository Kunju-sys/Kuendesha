-- Kuendesha: Tanzania driving app, first schema.
-- Run in the Supabase SQL editor (or `supabase db push`). Phone sign-in must be
-- enabled under Authentication > Providers > Phone, with an SMS provider.

create extension if not exists pgcrypto;

-- ---------- Tables ----------
create table public.schools (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  location text not null default '',
  price_lesson integer not null default 0,
  price_mock integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  name text not null default '',
  phone text not null default '',
  role text not null default 'learner' check (role in ('learner','instructor','school_admin','reviewer')),
  school_id uuid references public.schools on delete set null,
  licence_number text,
  licence_expiry date,
  created_at timestamptz not null default now()
);

-- Instructors added by a school admin before they have signed in.
create table public.instructor_invites (
  phone text primary key,
  name text not null,
  school_id uuid not null references public.schools on delete cascade,
  created_at timestamptz not null default now()
);

create table public.availability (
  id bigint generated always as identity primary key,
  instructor_id uuid not null references public.profiles on delete cascade,
  weekday smallint not null check (weekday between 1 and 7),
  start_hour smallint not null check (start_hour between 0 and 23),
  end_hour smallint not null check (end_hour between 1 and 24 and end_hour > start_hour)
);

create table public.blocked_days (
  instructor_id uuid not null references public.profiles on delete cascade,
  day date not null,
  primary key (instructor_id, day)
);

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references public.profiles on delete cascade,
  learner_name text not null default '',
  learner_phone text not null default '',
  instructor_id uuid not null references public.profiles on delete cascade,
  instructor_name text not null default '',
  school_id uuid not null references public.schools on delete cascade,
  kind text not null check (kind in ('lesson','mock_test')),
  start_at timestamptz not null,
  status text not null default 'pending' check (status in ('pending','accepted','declined','cancelled','done')),
  note text,
  created_at timestamptz not null default now()
);
-- One active booking per instructor per time.
create unique index bookings_one_active_slot on public.bookings (instructor_id, start_at)
  where status in ('pending','accepted');

create table public.practical_sessions (
  id uuid primary key default gen_random_uuid(),
  instructor_id uuid not null references public.profiles on delete cascade,
  learner_id uuid not null references public.profiles on delete cascade,
  date date not null,
  hours numeric(4,1) not null check (hours > 0),
  module smallint not null default 8,
  skills text[] not null default '{}',
  note text not null default '',
  created_at timestamptz not null default now()
);

create table public.attempts (
  id text primary key,
  learner_id uuid not null references public.profiles on delete cascade,
  kind text not null check (kind in ('practice','mock')),
  module smallint,
  score integer not null,
  total integer not null,
  passed boolean not null,
  wrong_by_module jsonb not null default '{}',
  created_at timestamptz not null default now()
);

create table public.question_reviews (
  question_id text primary key,
  status text not null check (status in ('draft','approved','rejected')),
  note text not null default '',
  reviewer_id uuid references public.profiles on delete set null,
  updated_at timestamptz not null default now()
);

-- ---------- Helpers ----------
create or replace function public.my_role() returns text
language sql stable security definer set search_path = public as $$
  select role from profiles where id = auth.uid()
$$;

create or replace function public.my_school() returns uuid
language sql stable security definer set search_path = public as $$
  select school_id from profiles where id = auth.uid()
$$;

-- New account: create a profile; apply an instructor invite for this phone.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare inv instructor_invites;
begin
  select * into inv from instructor_invites
   where regexp_replace(phone, '\D', '', 'g') = regexp_replace(coalesce(new.phone, ''), '\D', '', 'g');
  insert into profiles (id, phone, name, role, school_id)
  values (new.id, coalesce('+' || nullif(regexp_replace(coalesce(new.phone,''), '^\+', ''), ''), ''),
          coalesce(inv.name, ''),
          case when inv.phone is not null then 'instructor' else 'learner' end,
          inv.school_id);
  if inv.phone is not null then delete from instructor_invites where phone = inv.phone; end if;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- School admin adds an instructor (existing account is promoted, otherwise invited).
create or replace function public.invite_instructor(p_school uuid, p_name text, p_phone text) returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid;
begin
  if my_role() <> 'school_admin' or my_school() is distinct from p_school then
    raise exception 'not allowed';
  end if;
  select id into uid from profiles
   where regexp_replace(phone, '\D', '', 'g') = regexp_replace(p_phone, '\D', '', 'g');
  if uid is not null then
    update profiles set role = 'instructor', school_id = p_school, name = coalesce(nullif(name, ''), p_name) where id = uid;
  else
    insert into instructor_invites (phone, name, school_id) values (p_phone, p_name, p_school)
    on conflict (phone) do update set name = excluded.name, school_id = excluded.school_id;
  end if;
end $$;

create or replace function public.remove_instructor(p_instructor uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if my_role() <> 'school_admin' then raise exception 'not allowed'; end if;
  update profiles set role = 'learner', school_id = null
   where id = p_instructor and role = 'instructor' and school_id = my_school();
end $$;

-- Start times already taken for an instructor (no learner details).
create or replace function public.busy_times(p_instructor uuid) returns setof timestamptz
language sql stable security definer set search_path = public as $$
  select start_at from bookings
   where instructor_id = p_instructor and status in ('pending','accepted') and start_at > now() - interval '1 day'
$$;

-- Keep learner/instructor names on bookings correct whatever the client sends.
create or replace function public.fill_booking() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    new.learner_id := auth.uid();
    select name, phone into new.learner_name, new.learner_phone from profiles where id = new.learner_id;
    select name, school_id into new.instructor_name, new.school_id from profiles
     where id = new.instructor_id and role = 'instructor';
    if new.school_id is null then raise exception 'not an instructor'; end if;
    new.status := 'pending';
  end if;
  return new;
end $$;

create trigger bookings_fill before insert on public.bookings
  for each row execute function public.fill_booking();

-- ---------- Row level security ----------
alter table public.schools enable row level security;
alter table public.profiles enable row level security;
alter table public.instructor_invites enable row level security;
alter table public.availability enable row level security;
alter table public.blocked_days enable row level security;
alter table public.bookings enable row level security;
alter table public.practical_sessions enable row level security;
alter table public.attempts enable row level security;
alter table public.question_reviews enable row level security;

-- Schools: everyone signed in can read; school admins edit their own (or create one).
create policy schools_read on public.schools for select to authenticated using (true);
create policy schools_insert on public.schools for insert to authenticated with check (my_role() = 'school_admin');
create policy schools_update on public.schools for update to authenticated
  using (my_role() = 'school_admin' and id = my_school());

-- Profiles: own profile; instructors are public; staff see their learners.
create policy profiles_self on public.profiles for select to authenticated using (id = auth.uid());
create policy profiles_instructors on public.profiles for select to authenticated using (role = 'instructor');
create policy profiles_staff on public.profiles for select to authenticated using (
  exists (select 1 from bookings b where b.learner_id = profiles.id
          and (b.instructor_id = auth.uid() or (my_role() = 'school_admin' and b.school_id = my_school()))));
-- Users edit their own name/licence; role changes only via functions above.
create policy profiles_update_self on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid() and role = my_role());

create policy invites_admin on public.instructor_invites for select to authenticated
  using (my_role() = 'school_admin' and school_id = my_school());

-- Availability and days off: public read, instructor writes own.
create policy avail_read on public.availability for select to authenticated using (true);
create policy avail_write on public.availability for all to authenticated
  using (instructor_id = auth.uid()) with check (instructor_id = auth.uid());
create policy blocked_read on public.blocked_days for select to authenticated using (true);
create policy blocked_write on public.blocked_days for all to authenticated
  using (instructor_id = auth.uid()) with check (instructor_id = auth.uid());

-- Bookings
create policy bookings_read on public.bookings for select to authenticated using (
  learner_id = auth.uid() or instructor_id = auth.uid()
  or (my_role() = 'school_admin' and school_id = my_school()));
create policy bookings_insert on public.bookings for insert to authenticated with check (true);
create policy bookings_update on public.bookings for update to authenticated using (
  learner_id = auth.uid() or instructor_id = auth.uid()
  or (my_role() = 'school_admin' and school_id = my_school()));

-- Practical sessions: instructor writes; learner and school read.
create policy sessions_read on public.practical_sessions for select to authenticated using (
  learner_id = auth.uid() or instructor_id = auth.uid()
  or (my_role() = 'school_admin' and exists (select 1 from profiles p where p.id = instructor_id and p.school_id = my_school())));
create policy sessions_insert on public.practical_sessions for insert to authenticated
  with check (instructor_id = auth.uid() and my_role() = 'instructor');

-- Attempts: learner writes own; their instructors and school can read.
create policy attempts_own on public.attempts for all to authenticated
  using (learner_id = auth.uid()) with check (learner_id = auth.uid());
create policy attempts_staff on public.attempts for select to authenticated using (
  exists (select 1 from bookings b where b.learner_id = attempts.learner_id
          and (b.instructor_id = auth.uid() or (my_role() = 'school_admin' and b.school_id = my_school()))));

-- Question reviews: everyone reads (the app needs approvals); reviewers and admins write.
create policy reviews_read on public.question_reviews for select to anon, authenticated using (true);
create policy reviews_write on public.question_reviews for all to authenticated
  using (my_role() in ('reviewer','school_admin')) with check (my_role() in ('reviewer','school_admin'));
