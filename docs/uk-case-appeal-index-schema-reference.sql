-- UK Case & Appeal Index: consolidated schema reference
-- Supabase project: inhiiamepxwjtfyqlqir
-- Applied through Supabase migrations on 23 December 2026:
--   20261223233054_create_uk_case_appeal_index_foundation
--   20261223233145_complete_uk_case_appeal_index_security_indexes
-- This is a consolidated reference snapshot, not a migration to replay on the live database.
-- Access model: any permanent Dark Case Audio account (free membership or Plus) can read published material.
-- Anonymous sign-ins are excluded. Dark Case Plus is not required.
-- No browser admin/editor page and no member write permission exists.
-- The owner authorises all changes through ChatGPT connected maintenance actions.
-- Never expose service-role credentials in browser code.

begin;

create table if not exists public.uk_case_appeal_cases (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  summary text not null,
  case_type text not null,
  case_status text not null check (case_status in (
    'active_police_appeal','ongoing_investigation','unsolved_historic',
    'solved_conviction','conviction_quashed_review','archived_closed'
  )),
  nation text not null check (nation in ('England','Wales','Scotland','Northern Ireland')),
  region text,
  general_location text,
  police_force text,
  incident_start date,
  incident_end date,
  latest_appeal_date date,
  primary_appeal_url text,
  last_checked_at date,
  last_updated_at timestamptz not null default now(),
  keywords text[] not null default '{}',
  hero_image_url text,
  image_credit text,
  publish_state text not null default 'draft' check (publish_state in (
    'draft','researching','fact_checked','legal_review','approved',
    'published','needs_recheck','archived'
  )),
  editorial_approved boolean not null default false,
  legal_reviewed boolean not null default false,
  media_rights_checked boolean not null default false,
  featured boolean not null default false,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (incident_end is null or incident_start is null or incident_end >= incident_start)
);

create table if not exists public.uk_case_appeal_content (
  case_id uuid primary key references public.uk_case_appeal_cases(id) on delete cascade,
  background text,
  investigation_summary text,
  evidence_and_records text,
  court_history text,
  unresolved_questions text,
  victim_context text,
  updated_at timestamptz not null default now()
);

create table if not exists public.uk_case_appeal_appeals (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.uk_case_appeal_cases(id) on delete cascade,
  police_force text,
  appeal_title text not null,
  public_request text,
  appeal_published_at date,
  force_reference text,
  reward_text text,
  official_url text,
  contact_url text,
  appeal_status text not null default 'needs_recheck' check (appeal_status in ('active','superseded','closed','withdrawn','needs_recheck')),
  is_public boolean not null default false,
  last_checked_at date,
  superseded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.uk_case_appeal_sources (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.uk_case_appeal_cases(id) on delete cascade,
  publisher text,
  title text not null,
  source_type text not null default 'other' check (source_type in ('police','court','oversight','news','other')),
  publication_date date,
  event_date_if_known date,
  url text not null,
  accessed_at timestamptz not null default now(),
  supports_claim text,
  is_public boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.uk_case_appeal_timeline (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.uk_case_appeal_cases(id) on delete cascade,
  source_id uuid references public.uk_case_appeal_sources(id) on delete set null,
  event_date date,
  date_precision text not null default 'exact' check (date_precision in ('exact','approximate','date_range','unknown')),
  event_text text not null,
  attribution_type text not null default 'Not established',
  display_order integer not null default 0,
  is_public boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.uk_case_appeal_media (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.uk_case_appeal_cases(id) on delete cascade,
  media_type text not null check (media_type in ('image','video','document','other')),
  url text not null,
  caption text,
  credit text,
  permission_status text not null default 'not_checked',
  licence text,
  is_public boolean not null default false,
  display_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.uk_case_appeal_audio (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.uk_case_appeal_cases(id) on delete cascade,
  series_title text,
  episode_title text not null,
  episode_number integer,
  description text,
  narrator text,
  duration_seconds integer,
  audio_url text,
  release_date date,
  is_published boolean not null default false,
  display_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.uk_case_appeal_updates (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.uk_case_appeal_cases(id) on delete cascade,
  change_summary text not null,
  is_public boolean not null default false,
  created_at timestamptz not null default now()
);

-- Internal-only editorial material. Never exposed to ordinary members.
create table if not exists public.uk_case_appeal_editorial_notes (
  id uuid primary key default gen_random_uuid(),
  case_id uuid not null references public.uk_case_appeal_cases(id) on delete cascade,
  note_type text not null default 'editorial',
  note_text text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.uk_case_appeal_audit_log (
  id uuid primary key default gen_random_uuid(),
  case_id uuid references public.uk_case_appeal_cases(id) on delete set null,
  action text not null,
  detail jsonb not null default '{}'::jsonb,
  actor_id uuid,
  created_at timestamptz not null default now()
);

create index if not exists uk_case_appeal_cases_feed_idx
  on public.uk_case_appeal_cases (publish_state, latest_appeal_date desc, last_updated_at desc);
create index if not exists uk_case_appeal_cases_filters_idx
  on public.uk_case_appeal_cases (nation, case_status, case_type);
create index if not exists uk_case_appeal_appeals_case_date_idx
  on public.uk_case_appeal_appeals (case_id, appeal_published_at desc);
create index if not exists uk_case_appeal_sources_case_idx
  on public.uk_case_appeal_sources (case_id, publication_date desc);
create index if not exists uk_case_appeal_timeline_case_idx
  on public.uk_case_appeal_timeline (case_id, event_date, display_order);
create index if not exists uk_case_appeal_updates_case_idx
  on public.uk_case_appeal_updates (case_id, created_at desc);

-- Cover remaining foreign-key access paths and common admin/history lookups.
create index if not exists uk_case_appeal_timeline_source_idx
  on public.uk_case_appeal_timeline (source_id);
create index if not exists uk_case_appeal_media_case_order_idx
  on public.uk_case_appeal_media (case_id, display_order);
create index if not exists uk_case_appeal_audio_case_order_idx
  on public.uk_case_appeal_audio (case_id, display_order);
create index if not exists uk_case_appeal_editorial_notes_case_date_idx
  on public.uk_case_appeal_editorial_notes (case_id, created_at desc);
create index if not exists uk_case_appeal_audit_log_case_date_idx
  on public.uk_case_appeal_audit_log (case_id, created_at desc);

-- Require an authenticated/free member account for all reads. No anonymous access.
alter table public.uk_case_appeal_cases enable row level security;
alter table public.uk_case_appeal_content enable row level security;
alter table public.uk_case_appeal_appeals enable row level security;
alter table public.uk_case_appeal_sources enable row level security;
alter table public.uk_case_appeal_timeline enable row level security;
alter table public.uk_case_appeal_media enable row level security;
alter table public.uk_case_appeal_audio enable row level security;
alter table public.uk_case_appeal_updates enable row level security;
alter table public.uk_case_appeal_editorial_notes enable row level security;
alter table public.uk_case_appeal_audit_log enable row level security;

-- Website members receive read-only access to published material.
-- There is no browser-based editor or admin account for this feature.
revoke all on table public.uk_case_appeal_cases, public.uk_case_appeal_content,
  public.uk_case_appeal_appeals, public.uk_case_appeal_sources,
  public.uk_case_appeal_timeline, public.uk_case_appeal_media,
  public.uk_case_appeal_audio, public.uk_case_appeal_updates,
  public.uk_case_appeal_editorial_notes, public.uk_case_appeal_audit_log
  from PUBLIC, anon, authenticated;

grant select on table public.uk_case_appeal_cases,
  public.uk_case_appeal_content, public.uk_case_appeal_appeals,
  public.uk_case_appeal_sources, public.uk_case_appeal_timeline,
  public.uk_case_appeal_media, public.uk_case_appeal_audio,
  public.uk_case_appeal_updates to authenticated;

-- Verify a real, persistent Supabase Auth account, not a temporary anonymous sign-in.
-- The function lives in the non-exposed private schema and returns only a boolean.
create or replace function private.is_permanent_member()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from auth.users
    where id = (select auth.uid())
      and is_anonymous is false
  );
$$;

revoke all on function private.is_permanent_member() from PUBLIC, anon, authenticated;
grant usage on schema private to authenticated;
grant execute on function private.is_permanent_member() to authenticated;

-- Restrictive membership checks cannot be bypassed by another permissive SELECT policy.
create policy "Permanent members only - cases"
on public.uk_case_appeal_cases as restrictive for select to authenticated
using ((select private.is_permanent_member()));

create policy "Members can read published case records"
on public.uk_case_appeal_cases for select to authenticated
using (publish_state in ('published','archived'));

create policy "Permanent members only - case content"
on public.uk_case_appeal_content as restrictive for select to authenticated
using ((select private.is_permanent_member()));

create policy "Members can read published case content"
on public.uk_case_appeal_content for select to authenticated
using (exists (
  select 1 from public.uk_case_appeal_cases c
  where c.id = case_id and c.publish_state in ('published','archived')
));

create policy "Permanent members only - appeals"
on public.uk_case_appeal_appeals as restrictive for select to authenticated
using ((select private.is_permanent_member()));

create policy "Members can read public appeals"
on public.uk_case_appeal_appeals for select to authenticated
using (is_public and exists (
  select 1 from public.uk_case_appeal_cases c
  where c.id = case_id and c.publish_state in ('published','archived')
));

create policy "Permanent members only - sources"
on public.uk_case_appeal_sources as restrictive for select to authenticated
using ((select private.is_permanent_member()));

create policy "Members can read public sources"
on public.uk_case_appeal_sources for select to authenticated
using (is_public and exists (
  select 1 from public.uk_case_appeal_cases c
  where c.id = case_id and c.publish_state in ('published','archived')
));

create policy "Permanent members only - chronology"
on public.uk_case_appeal_timeline as restrictive for select to authenticated
using ((select private.is_permanent_member()));

create policy "Members can read public chronology"
on public.uk_case_appeal_timeline for select to authenticated
using (is_public and exists (
  select 1 from public.uk_case_appeal_cases c
  where c.id = case_id and c.publish_state in ('published','archived')
));

create policy "Permanent members only - media"
on public.uk_case_appeal_media as restrictive for select to authenticated
using ((select private.is_permanent_member()));

create policy "Members can read public media"
on public.uk_case_appeal_media for select to authenticated
using (is_public and exists (
  select 1 from public.uk_case_appeal_cases c
  where c.id = case_id and c.publish_state in ('published','archived')
));

create policy "Permanent members only - audio"
on public.uk_case_appeal_audio as restrictive for select to authenticated
using ((select private.is_permanent_member()));

create policy "Members can read published audio"
on public.uk_case_appeal_audio for select to authenticated
using (is_published and exists (
  select 1 from public.uk_case_appeal_cases c
  where c.id = case_id and c.publish_state in ('published','archived')
));

create policy "Permanent members only - updates"
on public.uk_case_appeal_updates as restrictive for select to authenticated
using ((select private.is_permanent_member()));

create policy "Members can read public updates"
on public.uk_case_appeal_updates for select to authenticated
using (is_public and exists (
  select 1 from public.uk_case_appeal_cases c
  where c.id = case_id and c.publish_state in ('published','archived')
));

-- No authenticated member has INSERT, UPDATE or DELETE access.
-- Explicit deny-all policies are defence in depth for private editor/audit tables.
create policy "No client access to editorial notes"
on public.uk_case_appeal_editorial_notes as restrictive for all to anon, authenticated
using (false) with check (false);

create policy "No client access to audit log"
on public.uk_case_appeal_audit_log as restrictive for all to anon, authenticated
using (false) with check (false);

-- These tables still have no table grants for anon/authenticated.
-- Content changes are made only by the owner through explicitly authorised ChatGPT
-- connected maintenance actions using privileged project access, never from the browser.

commit;
