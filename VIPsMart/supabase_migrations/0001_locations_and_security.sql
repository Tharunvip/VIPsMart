-- ============================================================
-- VIPsMart · Migration 0001
-- Location-based serviceability + security hardening
-- Run in Supabase Dashboard → SQL Editor (after supabase_setup.sql).
-- ============================================================

-- ============================================================
-- 0. Admin helper — the ONLY source of admin authority.
--    Never trust role info coming from Flutter.
-- ============================================================
create or replace function public.is_current_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admin_roles
    where user_id = auth.uid()
  );
$$;

-- ============================================================
-- 1. Admin roles
-- ============================================================
create table if not exists public.admin_roles (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  role       text not null default 'super_admin' check (role in ('super_admin','operations')),
  granted_at timestamptz not null default now(),
  granted_by uuid references auth.users (id)
);

alter table public.admin_roles enable row level security;

create policy "admin_roles_read_own" on public.admin_roles
  for select using (auth.uid() = user_id or public.is_current_admin());

-- No client-writable policies: admin roles are granted only via SQL editor
-- or the Dashboard (documented in DEPLOYMENT.md).

-- ============================================================
-- 2. Serviceable locations (admin-managed delivery areas)
-- ============================================================
create table if not exists public.serviceable_locations (
  id                   uuid primary key default gen_random_uuid(),
  name                 text not null,
  state                text not null default '',
  district             text not null default '',
  city                 text not null default '',
  is_active            boolean not null default true,
  delivery_fee         numeric(10,2) not null default 29.00,
  min_order_value      numeric(10,2) not null default 0,
  est_delivery_minutes int not null default 35,
  center_lat           double precision,
  center_lng           double precision,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);

create index if not exists serviceable_locations_active_idx
  on public.serviceable_locations (is_active);

alter table public.serviceable_locations enable row level security;

create policy "locations_read" on public.serviceable_locations
  for select using (true);  -- public: the app must check serviceability pre-login
create policy "locations_admin_write" on public.serviceable_locations
  for all using (public.is_current_admin()) with check (public.is_current_admin());

create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

drop trigger if exists serviceable_locations_touch on public.serviceable_locations;
create trigger serviceable_locations_touch
  before update on public.serviceable_locations
  for each row execute function public.touch_updated_at();

-- ============================================================
-- 3. Location PIN codes
-- ============================================================
create table if not exists public.location_pin_codes (
  location_id uuid not null references public.serviceable_locations (id) on delete cascade,
  pin_code    char(6) not null check (pin_code ~ '^[1-9][0-9]{5}$'),
  primary key (location_id, pin_code)
);

create index if not exists location_pin_codes_pin_idx
  on public.location_pin_codes (pin_code);

alter table public.location_pin_codes enable row level security;

create policy "pin_codes_read" on public.location_pin_codes
  for select using (true);
create policy "pin_codes_admin_write" on public.location_pin_codes
  for all using (public.is_current_admin()) with check (public.is_current_admin());

-- ============================================================
-- 4. Customer addresses (multiple saved delivery addresses)
-- ============================================================
create table if not exists public.customer_addresses (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users (id) on delete cascade,
  label         text not null default 'Home',
  receiver_name text not null default '',
  phone         text not null default '',
  line1         text not null default '',
  line2         text not null default '',
  landmark      text not null default '',
  pin_code      char(6) not null check (pin_code ~ '^[1-9][0-9]{5}$'),
  lat           double precision,
  lng           double precision,
  location_id   uuid references public.serviceable_locations (id) on delete set null,
  is_default    boolean not null default false,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index if not exists customer_addresses_user_idx
  on public.customer_addresses (user_id);
create index if not exists customer_addresses_location_idx
  on public.customer_addresses (location_id);

alter table public.customer_addresses enable row level security;

create policy "addresses_own_select" on public.customer_addresses
  for select using (auth.uid() = user_id or public.is_current_admin());
create policy "addresses_own_insert" on public.customer_addresses
  for insert with check (auth.uid() = user_id);
create policy "addresses_own_update" on public.customer_addresses
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "addresses_own_delete" on public.customer_addresses
  for delete using (auth.uid() = user_id);

-- ============================================================
-- 5. Delivery-area requests ("Notify me when available")
-- ============================================================
create table if not exists public.delivery_area_requests (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid references auth.users (id) on delete set null,
  pin_code    char(6) not null check (pin_code ~ '^[1-9][0-9]{5}$'),
  raw_address text not null default '',
  lat         double precision,
  lng         double precision,
  phone       text not null default '',
  status      text not null default 'new' check (status in ('new','notified','launched','dismissed')),
  created_at  timestamptz not null default now()
);

create index if not exists delivery_area_requests_pin_idx
  on public.delivery_area_requests (pin_code);

alter table public.delivery_area_requests enable row level security;

create policy "area_requests_insert_own" on public.delivery_area_requests
  for insert with check (auth.uid() = user_id or auth.uid() is null);
create policy "area_requests_select_own" on public.delivery_area_requests
  for select using (auth.uid() = user_id or public.is_current_admin());
create policy "area_requests_admin_update" on public.delivery_area_requests
  for update using (public.is_current_admin()) with check (public.is_current_admin());

-- ============================================================
-- 6. Location ↔ catalog mappings
--    (catalog tables use text keys: shops.name, products.id, categories.name)
-- ============================================================
create table if not exists public.shop_locations (
  shop_name   text not null references public.shops (name) on delete cascade,
  location_id uuid not null references public.serviceable_locations (id) on delete cascade,
  primary key (shop_name, location_id)
);
create index if not exists shop_locations_location_idx on public.shop_locations (location_id);

create table if not exists public.location_categories (
  location_id uuid not null references public.serviceable_locations (id) on delete cascade,
  category    text not null references public.categories (name) on delete cascade,
  primary key (location_id, category)
);
create index if not exists location_categories_category_idx on public.location_categories (category);

create table if not exists public.location_products (
  location_id uuid not null references public.serviceable_locations (id) on delete cascade,
  product_id  text not null references public.products (id) on delete cascade,
  primary key (location_id, product_id)
);
create index if not exists location_products_product_idx on public.location_products (product_id);

alter table public.shop_locations       enable row level security;
alter table public.location_categories  enable row level security;
alter table public.location_products    enable row level security;

create policy "shop_locations_read" on public.shop_locations
  for select using (true);
create policy "shop_locations_admin_write" on public.shop_locations
  for all using (public.is_current_admin()) with check (public.is_current_admin());

create policy "loc_categories_read" on public.location_categories
  for select using (true);
create policy "loc_categories_admin_write" on public.location_categories
  for all using (public.is_current_admin()) with check (public.is_current_admin());

create policy "loc_products_read" on public.location_products
  for select using (true);
create policy "loc_products_admin_write" on public.location_products
  for all using (public.is_current_admin()) with check (public.is_current_admin());

-- ============================================================
-- 7. Harden existing catalog + orders writes (admin only)
-- ============================================================
drop policy if exists "catalog_write" on public.products;
drop policy if exists "banner_write"  on public.banners;
drop policy if exists "cat_write"     on public.categories;
drop policy if exists "shop_write"    on public.shops;
drop policy if exists "order_write"   on public.orders;

create policy "catalog_admin_write" on public.products
  for all using (public.is_current_admin()) with check (public.is_current_admin());
create policy "banner_admin_write" on public.banners
  for all using (public.is_current_admin()) with check (public.is_current_admin());
create policy "cat_admin_write" on public.categories
  for all using (public.is_current_admin()) with check (public.is_current_admin());
create policy "shop_admin_write" on public.shops
  for all using (public.is_current_admin()) with check (public.is_current_admin());

-- Orders: customers can read/insert own orders; admins manage all.
alter table public.orders add column if not exists user_id uuid references auth.users (id) on delete set null;

drop policy if exists "order_read" on public.orders;
create policy "order_read" on public.orders
  for select using (
    public.is_current_admin()
    or (auth.role() = 'authenticated' and payload->>'customerId' = auth.uid()::text)
  );
-- Direct inserts (offline sync path) are only accepted when the order
-- carries the customer's own auth id AND a currently serviceable, active
-- delivery PIN. The preferred path is the create_order() RPC, which the
-- security-definer function validates server-side.
create policy "order_insert_checked" on public.orders
  for insert with check (
    public.is_current_admin()
    or (
      auth.role() = 'authenticated'
      and payload->>'customerId' = auth.uid()::text
      and coalesce(
        public.check_serviceability(payload->>'deliveryPin')->>'state',
        'unavailable'
      ) = 'available'
    )
  );
create policy "order_update_own_or_admin" on public.orders
  for update using (
    public.is_current_admin()
    or (auth.role() = 'authenticated' and payload->>'customerId' = auth.uid()::text)
  ) with check (
    public.is_current_admin()
    or (auth.role() = 'authenticated' and payload->>'customerId' = auth.uid()::text)
  );
create policy "order_admin_delete" on public.orders
  for delete using (public.is_current_admin());

-- ============================================================
-- 8. Backend-authoritative serviceability check
--    PIN code is the authority in v1 (polygon PostGIS is a future step).
-- ============================================================
create or replace function public.check_serviceability(
  p_pin text,
  p_lat double precision default null,
  p_lng double precision default null
)
returns json
language sql
stable
security definer
set search_path = public
as $$
  select case
    when p_pin !~ '^[1-9][0-9]{5}$' then
      json_build_object('state', 'unavailable', 'location_id', null, 'location', null)
    when exists (
      select 1
      from public.location_pin_codes pc
      join public.serviceable_locations l on l.id = pc.location_id
      where pc.pin_code = p_pin and not l.is_active
    ) then
      json_build_object('state', 'inactive', 'location_id', null, 'location', null)
    when exists (
      select 1
      from public.location_pin_codes pc
      join public.serviceable_locations l on l.id = pc.location_id
      where pc.pin_code = p_pin and l.is_active
    ) then (
      select json_build_object(
        'state', 'available',
        'location_id', l.id,
        'location', json_build_object(
          'id', l.id,
          'name', l.name,
          'state', l.state,
          'district', l.district,
          'city', l.city,
          'delivery_fee', l.delivery_fee,
          'min_order_value', l.min_order_value,
          'est_delivery_minutes', l.est_delivery_minutes
        )
      )
      from public.location_pin_codes pc
      join public.serviceable_locations l on l.id = pc.location_id
      where pc.pin_code = p_pin and l.is_active
      limit 1
    )
    else
      json_build_object('state', 'unavailable', 'location_id', null, 'location', null)
  end
$$;

grant execute on function public.check_serviceability(text, double precision, double precision)
  to anon, authenticated;

-- ============================================================
-- 9. Location-scoped catalog for customers
--    Returns only active shops / enabled categories / enabled products.
-- ============================================================
create or replace function public.get_location_catalog(p_location_id uuid)
returns json
language sql
stable
security definer
set search_path = public
as $$
  select case
    when not exists (
      select 1 from public.serviceable_locations
      where id = p_location_id and is_active
    ) then json_build_object('shops', '[]'::json, 'categories', '[]'::json, 'products', '[]'::json)
    else json_build_object(
      'shops', (
        select coalesce(json_agg(s), '[]'::json)
        from public.shops s
        join public.shop_locations sl on sl.shop_name = s.name
        where sl.location_id = p_location_id
      ),
      'categories', (
        select coalesce(json_agg(c), '[]'::json)
        from public.categories c
        join public.location_categories lc on lc.category = c.name
        where lc.location_id = p_location_id
      ),
      'products', (
        select coalesce(json_agg(p), '[]'::json)
        from public.products p
        join public.location_products lp on lp.product_id = p.id
        where lp.location_id = p_location_id
      )
    )
  end
$$;

grant execute on function public.get_location_catalog(uuid) to anon, authenticated;

-- ============================================================
-- 10. Order placement — revalidates serviceability server-side.
-- ============================================================
create or replace function public.create_order(p_payload jsonb, p_pin text)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_check   json;
  v_order_id text;
begin
  if auth.uid() is null then
    raise exception 'AUTH_REQUIRED' using hint = 'Sign in before placing an order.';
  end if;

  v_check := public.check_serviceability(p_pin);
  if v_check->>'state' = 'inactive' then
    raise exception 'LOCATION_INACTIVE' using hint = 'Delivery is temporarily suspended in this area.';
  end if;
  if v_check->>'state' <> 'available' then
    raise exception 'LOCATION_UNAVAILABLE' using hint = 'VIPsMart is not available in this area.';
  end if;

  v_order_id := coalesce(p_payload->>'id', gen_random_uuid()::text);

  insert into public.orders (id, user_id, payload, updated_at)
  values (v_order_id, auth.uid(), p_payload, now())
  on conflict (id) do update
    set payload = excluded.payload,
        updated_at = now();

  return json_build_object('id', v_order_id, 'state', 'available',
    'location', v_check->'location');
end $$;

grant execute on function public.create_order(jsonb, text) to authenticated;

-- ============================================================
-- 11. Done. Seed admin + first location via SQL editor, e.g.:
--     insert into public.admin_roles (user_id) values ('<admin-auth-user-uuid>');
--     See DEPLOYMENT.md.
-- ============================================================
