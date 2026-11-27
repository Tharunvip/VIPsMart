-- ============================================================
-- VIPsMart · Supabase backend setup
-- Run this once in Supabase Dashboard → SQL Editor.
-- ============================================================

-- ---------- 1. Profiles (one row per auth user) ----------
create table if not exists public.profiles (
  id              uuid primary key references auth.users (id) on delete cascade,
  email           text,
  display_name    text,
  photo_url       text,
  phone_number    text,
  role            text,
  registered_roles jsonb default '[]'::jsonb,
  is_admin        boolean default false,
  created_at      timestamptz default now(),
  updated_at      timestamptz default now()
);

alter table public.profiles enable row level security;

create policy "profiles_select_own"    on public.profiles for select using (auth.uid() = id);
create policy "profiles_insert_own"    on public.profiles for insert with check (auth.uid() = id);
create policy "profiles_update_own"    on public.profiles for update using (auth.uid() = id);
create policy "profiles_select_public" on public.profiles for select using (true);

-- Auto-create a profile row whenever someone signs up.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer as $$
begin
  insert into public.profiles (id, email, display_name, photo_url)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'display_name', new.raw_user_meta_data->>'name'),
    coalesce(new.raw_user_meta_data->>'avatar_url', new.raw_user_meta_data->>'picture')
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------- 2. Marketplace catalog ----------
create table if not exists public.products (
  id            text primary key,
  name          text not null,
  category      text not null default 'Groceries',
  price         int  not null default 0,
  unit          text default 'each',
  image         text default '',
  tag           text default 'Fresh',
  owner         text not null default 'admin',   -- admin | shop
  shop          text default '',
  stock         int  default 0,
  available     boolean default true,
  rating        double precision default 4.8,
  vegetarian    boolean default true,
  minutes       int default 25,
  description   text default '',
  menu_category text default 'Main course',
  custom        boolean default true,
  updated_at    timestamptz default now()
);

create table if not exists public.banners (
  id           text primary key,
  title        text not null,
  subtitle     text default '',
  image        text default '',
  owner        text not null default 'admin',   -- admin | shop
  kind         text not null default 'promo',   -- promo | special
  shop         text default '',
  product_name text default '',
  active       boolean default true,
  updated_at   timestamptz default now()
);

create table if not exists public.categories (
  name       text primary key,
  image      text default '',
  updated_at timestamptz default now()
);

create table if not exists public.shops (
  name       text primary key,
  cuisine    text default '',
  location   text default '',
  hours      text default '',
  image      text default '',
  open       boolean default true,
  owner_uid  text default '',
  updated_at timestamptz default now()
);

create table if not exists public.orders (
  id       text primary key,
  payload  jsonb not null,
  updated_at timestamptz default now()
);

alter table public.products   enable row level security;
alter table public.banners    enable row level security;
alter table public.categories enable row level security;
alter table public.shops      enable row level security;
alter table public.orders     enable row level security;

-- Everyone signed-in can read the catalog...
create policy "catalog_read" on public.products   for select using (true);
create policy "banner_read"  on public.banners    for select using (true);
create policy "cat_read"     on public.categories for select using (true);
create policy "shop_read"    on public.shops      for select using (true);
create policy "order_read"   on public.orders     for select using (auth.role() = 'authenticated');

-- ...but only authenticated users can write (admins/partners manage the
-- catalog from the app). Tighten per-role once you add an is_admin claim.
create policy "catalog_write" on public.products   for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "banner_write"  on public.banners    for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "cat_write"     on public.categories for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "shop_write"    on public.shops      for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "order_write"   on public.orders     for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');

-- ---------- 3. Storage bucket for product / banner / shop images ----------
insert into storage.buckets (id, name, public)
values ('vipsmart-media', 'vipsmart-media', true)
on conflict (id) do nothing;

create policy "media_public_read" on storage.objects
  for select using (bucket_id = 'vipsmart-media');

create policy "media_auth_write" on storage.objects
  for insert with check (bucket_id = 'vipsmart-media' and auth.role() = 'authenticated');

create policy "media_auth_update" on storage.objects
  for update using (bucket_id = 'vipsmart-media' and auth.role() = 'authenticated');

create policy "media_auth_delete" on storage.objects
  for delete using (bucket_id = 'vipsmart-media' and auth.role() = 'authenticated');

-- ---------- 4. Seed the default categories ----------
insert into public.categories (name, image) values
  ('Groceries',  'https://images.unsplash.com/photo-1542838132-92c53300491e?w=700'),
  ('Meat',       'https://images.unsplash.com/photo-1607623814075-e51df1bdc82f?w=700'),
  ('Fish',       'https://images.unsplash.com/photo-1534604973900-c43ab4c2e0ab?w=700'),
  ('Vegetables', 'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=700'),
  ('Fruits',     'https://images.unsplash.com/photo-1610832958506-aa56368176cf?w=700'),
  ('Eggs',       'https://images.unsplash.com/photo-1506976785307-8732e854ad03?w=700'),
  ('Medicines',  'https://images.unsplash.com/photo-1587854692152-cbe660dbde88?w=700')
on conflict (name) do nothing;
