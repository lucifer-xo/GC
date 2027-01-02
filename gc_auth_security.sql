-- GC account security: session visibility and username-login throttling.
-- Run once in Supabase Dashboard → SQL Editor.
-- Never expose auth.sessions or the login-attempt table directly to clients.

begin;

create or replace function public.gc_list_my_auth_sessions()
returns table (
  session_id uuid,
  created_at timestamptz,
  updated_at timestamptz,
  user_agent text,
  ip_address text,
  assurance_level text,
  is_current boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    s.id,
    s.created_at,
    s.updated_at,
    s.user_agent,
    s.ip::text,
    s.aal::text,
    s.id = nullif(auth.jwt() ->> 'session_id', '')::uuid
  from auth.sessions s
  where s.user_id = auth.uid()
    and (s.not_after is null or s.not_after > now())
  order by s.updated_at desc nulls last;
$$;

revoke all on function public.gc_list_my_auth_sessions() from public, anon;
grant execute on function public.gc_list_my_auth_sessions() to authenticated;

create table if not exists public.gc_username_login_attempts (
  id bigint generated always as identity primary key,
  ip_hash text not null,
  attempted_at timestamptz not null default now()
);

create index if not exists gc_username_login_attempts_ip_time
  on public.gc_username_login_attempts(ip_hash, attempted_at desc);

alter table public.gc_username_login_attempts enable row level security;
revoke all on public.gc_username_login_attempts from public, anon, authenticated;

create or replace function public.gc_allow_username_login(p_ip_hash text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  recent_attempts integer;
begin
  if p_ip_hash is null or length(p_ip_hash) < 32 or length(p_ip_hash) > 128 then
    return false;
  end if;

  -- Serialize attempts for one source IP so concurrent requests cannot skip
  -- the limit. Edge Function service-role access is the only permitted caller.
  perform pg_advisory_xact_lock(hashtext(p_ip_hash)::bigint);

  delete from public.gc_username_login_attempts
    where attempted_at < now() - interval '24 hours';

  select count(*)::integer
    into recent_attempts
    from public.gc_username_login_attempts
    where ip_hash = p_ip_hash
      and attempted_at > now() - interval '15 minutes';

  if recent_attempts >= 12 then
    return false;
  end if;

  insert into public.gc_username_login_attempts(ip_hash, attempted_at)
    values (p_ip_hash, now());

  return true;
end;
$$;

revoke all on function public.gc_allow_username_login(text) from public, anon, authenticated;
grant execute on function public.gc_allow_username_login(text) to service_role;

notify pgrst, 'reload schema';
commit;
