-- CRIMETRACK UK — DATABASE FOUNDATION DRAFT
-- PREVIEW BRANCH ONLY. This file is a design draft and has NOT been applied to Supabase.
-- Generate a timestamped migration with the Supabase CLI after review.
--
-- Access rule:
--   * CrimeTrack case content is available to ordinary signed-in Dark Case Audio members.
--   * Dark Case Plus is NOT required.
--   * Anonymous users, including anonymous-auth sessions, cannot read case data.
--   * Admin writes are restricted to the separate private.crime_track_admins allowlist.
--   * No tip/evidence submission table is created.

create schema if not exists private;

create table if not exists private.crime_track_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table private.crime_track_admins enable row level security;
revoke all on private.crime_track_admins from anon, authenticated;

create table if not exists public.crime_track_cases (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9-]{1,120}$'),
  title text not null,
  subtitle text,
  summary text not null default '',
  case_type text not null check (case_type in ('murder','missing_person','serious_assault','robbery','sexual_offence','fraud','organised_crime','other')),
  status text not null check (status in ('active_police_appeal','ongoing_investigation','unsolved_historic','solved_conviction','conviction_quashed_review','archived_closed')),
  nation text not null check (nation in ('England','Wales','Scotland','Northern Ireland')),
  region text,
  general_location text,
  incident_start date,
  incident_end date,
  latest_appeal_date date,
  police_force text,
  primary_appeal_url text,
  last_checked_at timestamptz,
  next_review_at timestamptz,
  last_updated_at timestamptz not null default now(),
  featured boolean not null default false,
  publish_status text not null default 'draft' check (publish_status in ('draft','researching','fact_checked','legal_review','approved','published','needs_recheck','archived')),
  hero_image_url text,
  image_credit text,
  legal_review_required boolean not null default false,
  legal_review_completed_at timestamptz,
  image_rights_checked boolean not null default false,
  editorial_approved_at timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.crime_track_case_content (
  case_id uuid primary key references public.crime_track_cases(id) on delete cascade,
  background text not null default '',
  victim_context text not null default '',
  investigation_summary text not null default '',
  court_history text not null default '',
  unresolved_questions text not null default '',
  public_notes text not null default '',
  updated_at timestamptz not null default now()
);

create table if not exists public.crime_track_sources (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.crime_track_cases(id) on delete cascade,
  publisher text not null,
  title text not null,
  source_type text not null,
  publication_date date,
  event_date_if_known date,
  url text not null,
  accessed_at timestamptz not null default now(),
  supports_claim text not null default '',
  limitations text not null default '',
  display_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.crime_track_appeals (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.crime_track_cases(id) on delete cascade,
  police_force text not null,
  appeal_title text not null default '',
  appeal_text text not null default '',
  appeal_published_at date,
  source_url text not null,
  force_reference text,
  requested_information text not null default '',
  contact_route text not null default '',
  reward_text text,
  appeal_status text not null default 'current' check (appeal_status in ('current','superseded','closed','withdrawn','needs_recheck')),
  last_checked_at timestamptz,
  superseded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.crime_track_timeline (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.crime_track_cases(id) on delete cascade,
  event_date date,
  approximate_time text,
  event_text text not null,
  attribution_type text not null default 'source_attributed',
  display_order integer not null default 0,
  public_visibility boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.crime_track_timeline_sources (
  timeline_id uuid not null references public.crime_track_timeline(id) on delete cascade,
  source_id uuid not null references public.crime_track_sources(id) on delete cascade,
  primary key (timeline_id, source_id)
);

create table if not exists public.crime_track_media (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.crime_track_cases(id) on delete cascade,
  media_type text not null check (media_type in ('image','video','document','map','other')),
  url text not null,
  caption text not null default '',
  credit text not null default '',
  permission_status text not null default 'pending' check (permission_status in ('pending','licensed','permission_granted','link_only','not_permitted')),
  licence text,
  display_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.crime_track_audio (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.crime_track_cases(id) on delete cascade,
  series_title text not null default '',
  episode_title text not null,
  episode_number integer,
  description text not null default '',
  narrator text,
  duration_seconds integer,
  audio_url text,
  release_date date,
  is_published boolean not null default false,
  display_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.crime_track_updates (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.crime_track_cases(id) on delete cascade,
  update_date date not null default current_date,
  update_text text not null,
  change_reason text not null default '',
  is_public boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists private.crime_track_editorial_notes (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.crime_track_cases(id) on delete cascade,
  note text not null,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
alter table private.crime_track_editorial_notes enable row level security;
revoke all on private.crime_track_editorial_notes from anon;
grant select, insert, update, delete on private.crime_track_editorial_notes to authenticated;

create index if not exists crime_track_cases_public_order_idx
  on public.crime_track_cases (publish_status, latest_appeal_date desc, last_updated_at desc);
create index if not exists crime_track_cases_filters_idx
  on public.crime_track_cases (nation, case_type, status);
create index if not exists crime_track_appeals_case_status_date_idx
  on public.crime_track_appeals (case_id, appeal_status, appeal_published_at desc);
create index if not exists crime_track_timeline_case_date_idx
  on public.crime_track_timeline (case_id, event_date, display_order);
create index if not exists crime_track_sources_case_order_idx
  on public.crime_track_sources (case_id, publication_date desc, display_order);
create index if not exists crime_track_updates_case_date_idx
  on public.crime_track_updates (case_id, update_date desc);

create or replace function private.is_crime_track_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select exists (
    select 1
    from private.crime_track_admins a
    where a.user_id = (select auth.uid())
  );
$function$;

revoke all on function private.is_crime_track_admin() from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.is_crime_track_admin() to authenticated;

-- Never grant access to anonymous visitors. Authenticated access still excludes
-- anonymous-auth sessions; the owner's ordinary free account is sufficient.
grant select, insert, update, delete on
  public.crime_track_cases,
  public.crime_track_case_content,
  public.crime_track_sources,
  public.crime_track_appeals,
  public.crime_track_timeline,
  public.crime_track_timeline_sources,
  public.crime_track_media,
  public.crime_track_audio,
  public.crime_track_updates
to authenticated;
revoke all on
  public.crime_track_cases,
  public.crime_track_case_content,
  public.crime_track_sources,
  public.crime_track_appeals,
  public.crime_track_timeline,
  public.crime_track_timeline_sources,
  public.crime_track_media,
  public.crime_track_audio,
  public.crime_track_updates
from anon;

alter table public.crime_track_cases enable row level security;
alter table public.crime_track_case_content enable row level security;
alter table public.crime_track_sources enable row level security;
alter table public.crime_track_appeals enable row level security;
alter table public.crime_track_timeline enable row level security;
alter table public.crime_track_timeline_sources enable row level security;
alter table public.crime_track_media enable row level security;
alter table public.crime_track_audio enable row level security;
alter table public.crime_track_updates enable row level security;

create policy "CrimeTrack members read published cases"
on public.crime_track_cases for select to authenticated
using (
  (select auth.uid()) is not null
  and ((select auth.jwt()) ->> 'is_anonymous') is distinct from 'true'
  and publish_status = 'published'
);
create policy "CrimeTrack admins manage cases"
on public.crime_track_cases for all to authenticated
using (private.is_crime_track_admin())
with check (private.is_crime_track_admin());

create policy "CrimeTrack members read published case content"
on public.crime_track_case_content for select to authenticated
using (
  (select auth.uid()) is not null
  and ((select auth.jwt()) ->> 'is_anonymous') is distinct from 'true'
  and exists (
    select 1 from public.crime_track_cases c
    where c.id = case_id and c.publish_status = 'published'
  )
);
create policy "CrimeTrack admins manage case content"
on public.crime_track_case_content for all to authenticated
using (private.is_crime_track_admin())
with check (private.is_crime_track_admin());

create policy "CrimeTrack members read published case sources"
on public.crime_track_sources for select to authenticated
using (
  (select auth.uid()) is not null
  and ((select auth.jwt()) ->> 'is_anonymous') is distinct from 'true'
  and exists (select 1 from public.crime_track_cases c where c.id = case_id and c.publish_status = 'published')
);
create policy "CrimeTrack admins manage sources"
on public.crime_track_sources for all to authenticated
using (private.is_crime_track_admin())
with check (private.is_crime_track_admin());

create policy "CrimeTrack members read case appeals"
on public.crime_track_appeals for select to authenticated
using (
  (select auth.uid()) is not null
  and ((select auth.jwt()) ->> 'is_anonymous') is distinct from 'true'
  and exists (select 1 from public.crime_track_cases c where c.id = case_id and c.publish_status = 'published')
);
create policy "CrimeTrack admins manage appeals"
on public.crime_track_appeals for all to authenticated
using (private.is_crime_track_admin())
with check (private.is_crime_track_admin());

create policy "CrimeTrack members read visible chronology"
on public.crime_track_timeline for select to authenticated
using (
  (select auth.uid()) is not null
  and ((select auth.jwt()) ->> 'is_anonymous') is distinct from 'true'
  and public_visibility
  and exists (select 1 from public.crime_track_cases c where c.id = case_id and c.publish_status = 'published')
);
create policy "CrimeTrack admins manage chronology"
on public.crime_track_timeline for all to authenticated
using (private.is_crime_track_admin())
with check (private.is_crime_track_admin());

create policy "CrimeTrack members read chronology source links"
on public.crime_track_timeline_sources for select to authenticated
using (
  (select auth.uid()) is not null
  and ((select auth.jwt()) ->> 'is_anonymous') is distinct from 'true'
  and exists (
    select 1
    from public.crime_track_timeline t
    join public.crime_track_cases c on c.id = t.case_id
    where t.id = timeline_id and t.public_visibility and c.publish_status = 'published'
  )
);
create policy "CrimeTrack admins manage chronology source links"
on public.crime_track_timeline_sources for all to authenticated
using (private.is_crime_track_admin())
with check (private.is_crime_track_admin());

create policy "CrimeTrack members read cleared media"
on public.crime_track_media for select to authenticated
using (
  (select auth.uid()) is not null
  and ((select auth.jwt()) ->> 'is_anonymous') is distinct from 'true'
  and permission_status in ('licensed','permission_granted','link_only')
  and exists (select 1 from public.crime_track_cases c where c.id = case_id and c.publish_status = 'published')
);
create policy "CrimeTrack admins manage media"
on public.crime_track_media for all to authenticated
using (private.is_crime_track_admin())
with check (private.is_crime_track_admin());

create policy "CrimeTrack members read published audio"
on public.crime_track_audio for select to authenticated
using (
  (select auth.uid()) is not null
  and ((select auth.jwt()) ->> 'is_anonymous') is distinct from 'true'
  and is_published
  and exists (select 1 from public.crime_track_cases c where c.id = case_id and c.publish_status = 'published')
);
create policy "CrimeTrack admins manage audio"
on public.crime_track_audio for all to authenticated
using (private.is_crime_track_admin())
with check (private.is_crime_track_admin());

create policy "CrimeTrack members read public update history"
on public.crime_track_updates for select to authenticated
using (
  (select auth.uid()) is not null
  and ((select auth.jwt()) ->> 'is_anonymous') is distinct from 'true'
  and is_public
  and exists (select 1 from public.crime_track_cases c where c.id = case_id and c.publish_status = 'published')
);
create policy "CrimeTrack admins manage updates"
on public.crime_track_updates for all to authenticated
using (private.is_crime_track_admin())
with check (private.is_crime_track_admin());

create policy "CrimeTrack admins manage private editorial notes"
on private.crime_track_editorial_notes for all to authenticated
using (private.is_crime_track_admin())
with check (private.is_crime_track_admin());


-- Safe browser-callable status check: returns only a boolean and does not
-- expose the private admin allowlist or any user identifiers.
create or replace function public.is_crime_track_admin()
returns boolean
language sql
stable
set search_path = ''
as $function$
  select private.is_crime_track_admin();
$function$;
revoke all on function public.is_crime_track_admin() from public, anon;
grant execute on function public.is_crime_track_admin() to authenticated;

comment on schema private is 'Non-public application data and restricted helper functions.';
