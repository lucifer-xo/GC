-- Expand the message reaction choices used by the GC chat picker.
-- Run once in Supabase Dashboard -> SQL Editor.

begin;

alter table public.gc_message_reactions
  drop constraint if exists gc_message_reactions_reaction_check;

alter table public.gc_message_reactions
  add constraint gc_message_reactions_reaction_check
  check (reaction in (
    '❤️', '😂', '😮', '😢', '👍', '🙏', '🔥',
    '💯', '✅', '🥳', '👏', '😍'
  ));

commit;
