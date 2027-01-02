-- Repair migration for GC nickname and per-user chat preferences.
-- Run in Supabase SQL Editor after gc_social_messaging.sql.
-- Safe to run more than once.

begin;

create table if not exists public.gc_conversation_preferences (
  conversation_id uuid not null
    references public.gc_conversations(id) on delete cascade,
  user_id uuid not null
    references public.profiles(id) on delete cascade,
  nickname text,
  theme text not null default 'default'
    check (theme in (
      'default', 'violet', 'midnight', 'rose', 'ocean',
      'emerald', 'sunset', 'mono', 'cyber'
    )),
  updated_at timestamptz not null default now(),
  primary key (conversation_id, user_id),
  constraint gc_conversation_preferences_nickname_length
    check (nickname is null or char_length(nickname) <= 40)
);

-- Keep older installations compatible if the table existed with fewer fields.
alter table public.gc_conversation_preferences
  add column if not exists nickname text;
alter table public.gc_conversation_preferences
  add column if not exists theme text not null default 'default';
alter table public.gc_conversation_preferences
  add column if not exists updated_at timestamptz not null default now();

alter table public.gc_conversation_preferences enable row level security;
revoke all on public.gc_conversation_preferences from anon, public;
grant select, insert, update on public.gc_conversation_preferences to authenticated;

drop policy if exists "GC users read own conversation preferences"
  on public.gc_conversation_preferences;
create policy "GC users read own conversation preferences"
  on public.gc_conversation_preferences for select to authenticated
  using (
    user_id = auth.uid()
    and public.gc_is_conversation_member(conversation_id)
  );

drop policy if exists "GC users insert own conversation preferences"
  on public.gc_conversation_preferences;
create policy "GC users insert own conversation preferences"
  on public.gc_conversation_preferences for insert to authenticated
  with check (
    user_id = auth.uid()
    and public.gc_is_conversation_member(conversation_id)
  );

drop policy if exists "GC users update own conversation preferences"
  on public.gc_conversation_preferences;
create policy "GC users update own conversation preferences"
  on public.gc_conversation_preferences for update to authenticated
  using (
    user_id = auth.uid()
    and public.gc_is_conversation_member(conversation_id)
  )
  with check (
    user_id = auth.uid()
    and public.gc_is_conversation_member(conversation_id)
  );

notify pgrst, 'reload schema';
commit;
