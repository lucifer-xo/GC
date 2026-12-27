-- GC message delivery/read receipts.
-- Safe to apply to existing installations. Timestamps are stored in UTC.
begin;

alter table public.gc_messages
  add column if not exists delivered_at timestamptz,
  add column if not exists read_at timestamptz;

create index if not exists gc_messages_unread_by_conversation
  on public.gc_messages(conversation_id, sender_id, read_at)
  where read_at is null;

create or replace function public.gc_mark_conversation_read(target_conversation uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $gc_mark_read$
declare
  changed_count integer;
begin
  if auth.uid() is null
     or not public.gc_is_conversation_member(target_conversation) then
    raise exception 'Not a member of this conversation';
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
$gc_mark_read$;

revoke all on function public.gc_mark_conversation_read(uuid) from public;
grant execute on function public.gc_mark_conversation_read(uuid) to authenticated;

commit;
