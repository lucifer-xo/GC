-- GC interaction/privacy controls and unified notification inbox.
-- Apply once in Supabase SQL Editor after the existing GC social/content SQL.
-- This migration is idempotent and preserves existing account preferences.

begin;

-- ---------------------------------------------------------------------------
-- Per-account notification preferences
-- ---------------------------------------------------------------------------
create table if not exists public.gc_notification_preferences (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  content_likes_enabled boolean not null default true,
  content_comments_enabled boolean not null default true,
  friend_requests_enabled boolean not null default true,
  friend_accepts_enabled boolean not null default true,
  messages_enabled boolean not null default true,
  story_replies_enabled boolean not null default true,
  mentions_enabled boolean not null default true,
  updated_at timestamptz not null default now()
);

alter table public.gc_notification_preferences
  add column if not exists content_likes_enabled boolean not null default true,
  add column if not exists content_comments_enabled boolean not null default true,
  add column if not exists friend_requests_enabled boolean not null default true,
  add column if not exists friend_accepts_enabled boolean not null default true,
  add column if not exists messages_enabled boolean not null default true,
  add column if not exists story_replies_enabled boolean not null default true,
  add column if not exists mentions_enabled boolean not null default true,
  add column if not exists updated_at timestamptz not null default now();

alter table public.gc_notification_preferences enable row level security;
revoke all on public.gc_notification_preferences from anon, public;
grant select, insert, update on public.gc_notification_preferences to authenticated;

drop policy if exists "GC users read own notification preferences" on public.gc_notification_preferences;
create policy "GC users read own notification preferences"
  on public.gc_notification_preferences for select to authenticated
  using (user_id = auth.uid());

drop policy if exists "GC users insert own notification preferences" on public.gc_notification_preferences;
create policy "GC users insert own notification preferences"
  on public.gc_notification_preferences for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists "GC users update own notification preferences" on public.gc_notification_preferences;
create policy "GC users update own notification preferences"
  on public.gc_notification_preferences for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- Privacy and interaction preferences
-- ---------------------------------------------------------------------------
create table if not exists public.gc_user_preferences (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  friend_requests_enabled boolean not null default true,
  messages_enabled boolean not null default true,
  story_replies_from text not null default 'friends'
    check (story_replies_from in ('everyone', 'friends', 'nobody')),
  read_receipts_enabled boolean not null default true,
  show_online_status boolean not null default true,
  content_visibility text not null default 'everyone'
    check (content_visibility in ('everyone', 'friends')),
  last_seen_at timestamptz,
  updated_at timestamptz not null default now()
);

alter table public.gc_user_preferences
  add column if not exists friend_requests_enabled boolean not null default true,
  add column if not exists messages_enabled boolean not null default true,
  add column if not exists story_replies_from text not null default 'friends',
  add column if not exists read_receipts_enabled boolean not null default true,
  add column if not exists show_online_status boolean not null default true,
  add column if not exists content_visibility text not null default 'everyone',
  add column if not exists last_seen_at timestamptz,
  add column if not exists updated_at timestamptz not null default now();

alter table public.gc_user_preferences enable row level security;
revoke all on public.gc_user_preferences from anon, public;
grant select, insert, update on public.gc_user_preferences to authenticated;

drop policy if exists "GC users read own privacy preferences" on public.gc_user_preferences;
create policy "GC users read own privacy preferences"
  on public.gc_user_preferences for select to authenticated
  using (user_id = auth.uid());

drop policy if exists "GC users insert own privacy preferences" on public.gc_user_preferences;
create policy "GC users insert own privacy preferences"
  on public.gc_user_preferences for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists "GC users update own privacy preferences" on public.gc_user_preferences;
create policy "GC users update own privacy preferences"
  on public.gc_user_preferences for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create or replace function public.gc_user_allows_messages(target_user uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(
    (select p.messages_enabled
       from public.gc_user_preferences p
      where p.user_id = target_user),
    true
  );
$$;

create or replace function public.gc_can_view_profile_content(profile_owner uuid)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
      from public.profiles p
     where p.id = profile_owner
       and (
         p.id = auth.uid()
         or (
           not public.gc_is_blocked_between(auth.uid(), profile_owner)
           and (
             (
               not p.is_private
               and coalesce((
                 select pref.content_visibility
                   from public.gc_user_preferences pref
                  where pref.user_id = profile_owner
               ), 'everyone') = 'everyone'
             )
             or public.gc_are_friends(auth.uid(), profile_owner)
           )
         )
       )
  );
$$;

create or replace function public.gc_send_friend_request(target_user uuid)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  actor uuid := auth.uid();
  request_id uuid;
begin
  if actor is null then raise exception 'Authentication required'; end if;
  if target_user is null or target_user = actor then
    raise exception 'You cannot send a friend request to yourself';
  end if;
  if not exists (select 1 from public.profiles where id = target_user) then
    raise exception 'Profile not found';
  end if;
  if public.gc_is_blocked_between(actor, target_user) then
    raise exception 'This action is unavailable';
  end if;
  if not coalesce((
    select pref.friend_requests_enabled
      from public.gc_user_preferences pref
     where pref.user_id = target_user
  ), true) then
    raise exception 'This person is not accepting friend requests';
  end if;
  if public.gc_are_friends(actor, target_user) then
    raise exception 'You are already friends';
  end if;
  if exists (
    select 1 from public.gc_friend_requests
     where status = 'pending'
       and sender_id = target_user and receiver_id = actor
  ) then
    raise exception 'This person has already sent you a request. Accept it instead.';
  end if;

  insert into public.gc_friend_requests(sender_id, receiver_id, status)
  values (actor, target_user, 'pending')
  returning id into request_id;

  return request_id;
exception
  when unique_violation then
    raise exception 'A friend request already exists for this person';
end;
$$;

create or replace function public.gc_get_or_create_direct_conversation(target_user uuid)
returns public.gc_conversations
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  actor uuid := auth.uid();
  low_id uuid;
  high_id uuid;
  result public.gc_conversations;
begin
  if actor is null then raise exception 'Authentication required'; end if;
  if target_user is null or target_user = actor then raise exception 'Invalid conversation recipient'; end if;
  if public.gc_is_blocked_between(actor, target_user) then
    raise exception 'Messaging is unavailable';
  end if;
  if not public.gc_are_friends(actor, target_user) then
    raise exception 'You can message only accepted friends';
  end if;
  if not public.gc_user_allows_messages(target_user) then
    raise exception 'This person is not accepting new messages';
  end if;

  low_id := least(actor, target_user);
  high_id := greatest(actor, target_user);
  insert into public.gc_conversations(user_low, user_high)
  values (low_id, high_id)
  on conflict (user_low, user_high) do nothing;

  select * into result
    from public.gc_conversations
   where user_low = low_id and user_high = high_id;

  insert into public.gc_conversation_members(conversation_id, user_id)
  values (result.id, actor), (result.id, target_user)
  on conflict (conversation_id, user_id) do nothing;

  return result;
end;
$$;

-- Re-enforce message acceptance at insert time, not just when a conversation
-- is first opened. This closes the gap for an already-open conversation.
drop policy if exists "GC friends send messages" on public.gc_messages;
create policy "GC friends send messages"
  on public.gc_messages for insert to authenticated
  with check (
    sender_id = auth.uid()
    and public.gc_is_conversation_member(conversation_id)
    and exists (
      select 1
        from public.gc_conversations c
       where c.id = conversation_id
         and public.gc_are_friends(c.user_low, c.user_high)
         and not public.gc_is_blocked_between(c.user_low, c.user_high)
         and public.gc_user_allows_messages(
           case when c.user_low = auth.uid() then c.user_high else c.user_low end
         )
    )
  );

-- Respect the reader's choice: a conversation can still be read, but their
-- read timestamp is not written while read receipts are disabled.
create or replace function public.gc_mark_conversation_read(target_conversation uuid)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  changed_count integer;
begin
  if auth.uid() is null
     or not public.gc_is_conversation_member(target_conversation) then
    raise exception 'Not a member of this conversation';
  end if;

  if not coalesce((
    select pref.read_receipts_enabled
      from public.gc_user_preferences pref
     where pref.user_id = auth.uid()
  ), true) then
    return 0;
  end if;

  update public.gc_messages
     set delivered_at = coalesce(delivered_at, now()),
         read_at = coalesce(read_at, now())
   where conversation_id = target_conversation
     and sender_id <> auth.uid()
     and read_at is null;

  get diagnostics changed_count = row_count;
  return changed_count;
end;
$$;

-- ---------------------------------------------------------------------------
-- General notification inbox for friend requests, acceptances and messages.
-- Content likes/comments continue using gc_content_notifications.
-- ---------------------------------------------------------------------------
create table if not exists public.gc_notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  actor_id uuid not null references public.profiles(id) on delete cascade,
  event_type text not null check (
    event_type in ('friend_request', 'friend_accepted', 'message', 'story_reply', 'mention')
  ),
  reference_id uuid,
  preview text,
  created_at timestamptz not null default now(),
  read_at timestamptz,
  constraint gc_notifications_not_self check (recipient_id <> actor_id)
);

create index if not exists gc_notifications_inbox_idx
  on public.gc_notifications(recipient_id, created_at desc);

create index if not exists gc_notifications_reference_idx
  on public.gc_notifications(reference_id, event_type, created_at desc);

alter table public.gc_notifications enable row level security;
revoke all on public.gc_notifications from anon, public;
grant select, update (read_at) on public.gc_notifications to authenticated;

drop policy if exists "GC users read their own notifications" on public.gc_notifications;
create policy "GC users read their own notifications"
  on public.gc_notifications for select to authenticated
  using (recipient_id = auth.uid());

drop policy if exists "GC users mark their own notifications read" on public.gc_notifications;
create policy "GC users mark their own notifications read"
  on public.gc_notifications for update to authenticated
  using (recipient_id = auth.uid())
  with check (recipient_id = auth.uid());

create or replace function public.gc_create_social_notification(
  target_recipient uuid,
  target_actor uuid,
  target_type text,
  target_reference uuid,
  target_preview text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  enabled boolean := true;
begin
  if target_recipient is null or target_actor is null
     or target_recipient = target_actor then
    return;
  end if;

  select case target_type
    when 'friend_request' then pref.friend_requests_enabled
    when 'friend_accepted' then pref.friend_accepts_enabled
    when 'message' then pref.messages_enabled
    when 'story_reply' then pref.story_replies_enabled
    when 'mention' then pref.mentions_enabled
    else true
  end
    into enabled
    from public.gc_notification_preferences pref
   where pref.user_id = target_recipient;

  if coalesce(enabled, true) is false then return; end if;

  insert into public.gc_notifications(
    recipient_id, actor_id, event_type, reference_id, preview
  ) values (
    target_recipient, target_actor, target_type, target_reference,
    left(coalesce(target_preview, ''), 180)
  );
end;
$$;

create or replace function public.gc_notify_friend_request_event()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if tg_op = 'INSERT' and new.status = 'pending' then
    perform public.gc_create_social_notification(
      new.receiver_id, new.sender_id, 'friend_request', new.id, 'Sent you a friend request'
    );
  elsif tg_op = 'UPDATE'
     and old.status is distinct from new.status
     and new.status = 'accepted' then
    perform public.gc_create_social_notification(
      new.sender_id, new.receiver_id, 'friend_accepted', new.id, 'Accepted your friend request'
    );
  end if;
  return new;
end;
$$;

drop trigger if exists gc_social_friend_request_notification on public.gc_friend_requests;
create trigger gc_social_friend_request_notification
  after insert or update of status on public.gc_friend_requests
  for each row execute function public.gc_notify_friend_request_event();

create or replace function public.gc_notify_message_event()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  recipient uuid;
  message_preview text;
begin
  select case
    when c.user_low = new.sender_id then c.user_high
    else c.user_low
  end
    into recipient
    from public.gc_conversations c
   where c.id = new.conversation_id;

  if recipient is null or public.gc_is_blocked_between(new.sender_id, recipient) then
    return new;
  end if;

  message_preview := case
    when new.message_type = 'image' then 'Sent you a photo'
    when new.message_type = 'video' then 'Sent you a video'
    when new.message_type = 'gif' then 'Sent you a GIF'
    else left(coalesce(new.body, 'Sent you a message'), 180)
  end;

  perform public.gc_create_social_notification(
    recipient, new.sender_id, 'message', new.id, message_preview
  );
  return new;
end;
$$;

drop trigger if exists gc_social_message_notification on public.gc_messages;
create trigger gc_social_message_notification
  after insert on public.gc_messages
  for each row execute function public.gc_notify_message_event();

-- Keep the original likes/comments inbox in sync with its preference switches.
create or replace function public.gc_notify_content_like()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  recipient uuid;
  enabled boolean := true;
begin
  select p.user_id into recipient
    from public.gc_content_posts p
   where p.id = new.post_id;

  if recipient is null or recipient = new.user_id then return new; end if;

  select pref.content_likes_enabled into enabled
    from public.gc_notification_preferences pref
   where pref.user_id = recipient;

  if coalesce(enabled, true) then
    insert into public.gc_content_notifications(recipient_id, actor_id, post_id, event_type)
    values (recipient, new.user_id, new.post_id, 'like');
  end if;
  return new;
end;
$$;

create or replace function public.gc_notify_content_comment()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  recipient uuid;
  enabled boolean := true;
begin
  select p.user_id into recipient
    from public.gc_content_posts p
   where p.id = new.post_id;

  if recipient is null or recipient = new.user_id then return new; end if;

  select pref.content_comments_enabled into enabled
    from public.gc_notification_preferences pref
   where pref.user_id = recipient;

  if coalesce(enabled, true) then
    insert into public.gc_content_notifications(
      recipient_id, actor_id, post_id, event_type, comment_preview
    ) values (
      recipient, new.user_id, new.post_id, 'comment', left(trim(new.body), 180)
    );
  end if;
  return new;
end;
$$;

-- Presence heartbeat only changes the signed-in user's own record. Other
-- accounts can read it only when they are accepted friends and visibility is on.
create or replace function public.gc_update_my_presence()
returns timestamptz
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  actor uuid := auth.uid();
  visible boolean;
  result timestamptz;
begin
  if actor is null then raise exception 'Authentication required'; end if;

  select coalesce(pref.show_online_status, true) into visible
    from public.gc_user_preferences pref
   where pref.user_id = actor;

  insert into public.gc_user_preferences(user_id, last_seen_at)
  values (actor, case when coalesce(visible, true) then now() else null end)
  on conflict (user_id) do update
    set last_seen_at = case when coalesce(visible, true) then now() else null end,
        updated_at = now()
  returning last_seen_at into result;

  return result;
end;
$$;

create or replace function public.gc_get_friend_presence(target_user uuid)
returns timestamptz
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select pref.last_seen_at
    from public.gc_user_preferences pref
   where pref.user_id = target_user
     and pref.show_online_status = true
     and public.gc_are_friends(auth.uid(), target_user)
     and not public.gc_is_blocked_between(auth.uid(), target_user);
$$;

revoke all on function public.gc_user_allows_messages(uuid) from public;
revoke all on function public.gc_create_social_notification(uuid,uuid,text,uuid,text) from public;
revoke all on function public.gc_update_my_presence() from public;
revoke all on function public.gc_get_friend_presence(uuid) from public;
grant execute on function public.gc_user_allows_messages(uuid) to authenticated;
grant execute on function public.gc_update_my_presence() to authenticated;
grant execute on function public.gc_get_friend_presence(uuid) to authenticated;

do $$
begin
  execute 'alter publication supabase_realtime add table public.gc_notifications';
exception
  when duplicate_object then null;
  when undefined_object then null;
end;
$$;

notify pgrst, 'reload schema';
commit;
