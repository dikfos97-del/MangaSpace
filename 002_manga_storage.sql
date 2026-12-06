-- MangaSpace: public cover image storage.
-- Run in Supabase Dashboard -> SQL Editor after the initial schema.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'manga-covers',
  'manga-covers',
  true,
  10485760,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Anyone can view cover images because the manga catalogue is public.
drop policy if exists "Public can view manga covers" on storage.objects;
create policy "Public can view manga covers"
on storage.objects for select
to public
using (bucket_id = 'manga-covers');

-- Only signed-in MangaSpace administrators can upload, replace, or delete covers.
drop policy if exists "Admins can upload manga covers" on storage.objects;
create policy "Admins can upload manga covers"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'manga-covers'
  and public.is_mangaspace_admin()
);

drop policy if exists "Admins can update manga covers" on storage.objects;
create policy "Admins can update manga covers"
on storage.objects for update
to authenticated
using (
  bucket_id = 'manga-covers'
  and public.is_mangaspace_admin()
)
with check (
  bucket_id = 'manga-covers'
  and public.is_mangaspace_admin()
);

drop policy if exists "Admins can delete manga covers" on storage.objects;
create policy "Admins can delete manga covers"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'manga-covers'
  and public.is_mangaspace_admin()
);
