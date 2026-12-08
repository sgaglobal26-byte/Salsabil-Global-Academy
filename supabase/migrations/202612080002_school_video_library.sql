-- Admin-managed public video library for the Salsabil Global Academy website.
-- Apply this migration in the Supabase SQL Editor.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'school-videos',
  'school-videos',
  true,
  104857600,
  array['video/mp4','video/webm','video/ogg','video/quicktime']
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create table if not exists public.school_videos (
  id uuid primary key default gen_random_uuid(),
  title_bn text not null check (length(trim(title_bn)) between 2 and 180),
  title_en text,
  description_bn text,
  storage_path text not null unique,
  mime_type text not null check (mime_type in ('video/mp4','video/webm','video/ogg','video/quicktime')),
  file_size_bytes bigint not null check (file_size_bytes > 0 and file_size_bytes <= 104857600),
  is_published boolean not null default false,
  sort_order integer not null default 0,
  uploaded_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now()
);

alter table public.school_videos enable row level security;
drop policy if exists "school_videos_public_read" on public.school_videos;
create policy "school_videos_public_read" on public.school_videos
for select to anon, authenticated
using (is_published = true or public.sga_is_admin());
drop policy if exists "school_videos_admin_insert" on public.school_videos;
create policy "school_videos_admin_insert" on public.school_videos
for insert to authenticated
with check (public.sga_is_admin() and uploaded_by = (select auth.uid()));
drop policy if exists "school_videos_admin_update" on public.school_videos;
create policy "school_videos_admin_update" on public.school_videos
for update to authenticated
using (public.sga_is_admin())
with check (public.sga_is_admin());
drop policy if exists "school_videos_admin_delete" on public.school_videos;
create policy "school_videos_admin_delete" on public.school_videos
for delete to authenticated
using (public.sga_is_admin());

drop policy if exists "school_videos_storage_public_read" on storage.objects;
create policy "school_videos_storage_public_read" on storage.objects
for select to anon, authenticated
using (bucket_id = 'school-videos');
drop policy if exists "school_videos_storage_admin_insert" on storage.objects;
create policy "school_videos_storage_admin_insert" on storage.objects
for insert to authenticated
with check (bucket_id = 'school-videos' and public.sga_is_admin());
drop policy if exists "school_videos_storage_admin_update" on storage.objects;
create policy "school_videos_storage_admin_update" on storage.objects
for update to authenticated
using (bucket_id = 'school-videos' and public.sga_is_admin())
with check (bucket_id = 'school-videos' and public.sga_is_admin());
drop policy if exists "school_videos_storage_admin_delete" on storage.objects;
create policy "school_videos_storage_admin_delete" on storage.objects
for delete to authenticated
using (bucket_id = 'school-videos' and public.sga_is_admin());

comment on table public.school_videos is 'Admin-managed public videos displayed on the official Salsabil Global Academy website.';
