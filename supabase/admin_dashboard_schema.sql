-- Run this file in Supabase Dashboard > SQL Editor before using the admin app.
-- It creates the content catalogue, admin access controls, and an image bucket.

create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.content_items (
  id uuid primary key default gen_random_uuid(),
  content_type text not null check (content_type in ('mosque', 'place', 'food', 'event')),
  title text not null,
  description text,
  category text,
  district text,
  image_url text,
  latitude double precision,
  longitude double precision,
  google_maps_url text,
  rating numeric(2,1),
  starts_at timestamptz,
  ends_at timestamptz,
  is_published boolean not null default false,
  extra_details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where user_id = auth.uid());
$$;

alter table public.admins enable row level security;
alter table public.content_items enable row level security;

create policy "Admins can view admin list" on public.admins
  for select to authenticated using (public.is_admin());

create policy "Published content is public" on public.content_items
  for select using (is_published or public.is_admin());

create policy "Admins manage content" on public.content_items
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

insert into storage.buckets (id, name, public)
values ('content-images', 'content-images', true)
on conflict (id) do update set public = true;

create policy "Public can view content images" on storage.objects
  for select using (bucket_id = 'content-images');

create policy "Admins upload content images" on storage.objects
  for insert to authenticated with check (bucket_id = 'content-images' and public.is_admin());

create policy "Admins update content images" on storage.objects
  for update to authenticated using (bucket_id = 'content-images' and public.is_admin());

create policy "Admins delete content images" on storage.objects
  for delete to authenticated using (bucket_id = 'content-images' and public.is_admin());

-- After creating your admin user in the dashboard, make that account an admin:
-- insert into public.admins (user_id)
-- select id from auth.users where email = 'your-admin-email@example.com';
