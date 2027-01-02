-- Keep the full deleted message row in Realtime payloads.
-- This is required because live chat and inbox subscribers filter by conversation_id.
-- Run once in Supabase Dashboard -> SQL Editor.

begin;

alter table public.gc_messages replica identity full;

do $gc_realtime$
begin
  alter publication supabase_realtime add table public.gc_messages;
exception
  when duplicate_object then null;
  when undefined_object then null;
end;
$gc_realtime$;

notify pgrst, 'reload schema';
commit;
