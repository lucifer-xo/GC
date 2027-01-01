-- GC profile name fonts
-- Run in Supabase Dashboard → SQL Editor → New query → paste → Run.
-- Safe to run more than once.

alter table public.profiles
  add column if not exists name_font text not null default 'default',
  add column if not exists name_font_url text;

alter table public.profiles
  drop constraint if exists profiles_name_font_check;
alter table public.profiles
  add constraint profiles_name_font_check
  check (name_font in (
    'default',
    'jersey15',
    'playwriteAuTasGuides',
    'metalMania',
    'bebasNeue',
    'custom'
  ));

alter table public.profiles
  drop constraint if exists profiles_name_font_url_length;
alter table public.profiles
  add constraint profiles_name_font_url_length
  check (name_font_url is null or char_length(name_font_url) <= 2048);

grant insert (name_font, name_font_url)
  on table public.profiles to authenticated;
grant update (name_font, name_font_url)
  on table public.profiles to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'gc-profile-fonts',
  'gc-profile-fonts',
  true,
  2097152,
  array['font/ttf', 'font/otf', 'application/x-font-ttf', 'application/vnd.ms-opentype']::text[]
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "GC profile fonts are publicly readable" on storage.objects;
create policy "GC profile fonts are publicly readable"
  on storage.objects for select to public
  using (bucket_id = 'gc-profile-fonts');

drop policy if exists "GC users upload their own profile fonts" on storage.objects;
create policy "GC users upload their own profile fonts"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'gc-profile-fonts'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
