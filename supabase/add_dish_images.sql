-- Run this in your Supabase SQL Editor (one-time migration)

-- 1. Add image_url column to dishes table
alter table dishes add column if not exists image_url text;

-- 2. Create the dish-images storage bucket (public so images load without auth)
insert into storage.buckets (id, name, public)
values ('dish-images', 'dish-images', true)
on conflict (id) do nothing;

-- 3. Storage policies for dish-images bucket
create policy "public read dish images"
  on storage.objects for select
  using (bucket_id = 'dish-images');

create policy "public upload dish images"
  on storage.objects for insert
  with check (bucket_id = 'dish-images');

create policy "public update dish images"
  on storage.objects for update
  using (bucket_id = 'dish-images');
