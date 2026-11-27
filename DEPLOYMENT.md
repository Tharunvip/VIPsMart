# VIPsMart — Deployment & Configuration Guide

This guide covers Supabase setup for the admin console and cloud-backed
marketplace features. The mobile app currently uses local demo login and
registration: it does not send OTPs or verification emails and does not verify
phone-number ownership. Do not treat demo sign-in as production
authentication. Never commit Supabase service-role keys, signing keys, or
other private credentials.

---

## 1. Run the database migration

1. Open **Supabase Dashboard → SQL Editor**.
2. Run `VIPsMart/supabase_setup.sql` first **only if the tables don't already
   exist** (profiles, products, banners, categories, shops, orders).
3. Run `VIPsMart/supabase_migrations/0001_locations_and_security.sql`.

The migration creates:

| Table | Purpose |
|---|---|
| `admin_roles` | Verified administrators (the only source of admin authority) |
| `serviceable_locations` | Delivery areas with fee / min-order / ETA / status |
| `location_pin_codes` | PIN codes each location serves |
| `customer_addresses` | Customers' saved delivery addresses |
| `delivery_area_requests` | "Notify me when available" requests |
| `shop_locations`, `location_categories`, `location_products` | Which shops / categories / products serve each area |

It also:

- Hardens RLS so **only `admin_roles` members** can write the catalog and
  locations tables (previously *any* authenticated user could).
- Adds `orders.user_id` and order policies keyed to `payload->>'customerId'`
  and `payload->>'deliveryPin'`.
- Creates the backend-authoritative functions:
  - `check_serviceability(p_pin, p_lat, p_lng)` → `available | inactive | unavailable`
  - `get_location_catalog(p_location_id)` → location-filtered catalog
  - `create_order(p_payload, p_pin)` → validates serviceability before insert
  - `is_current_admin()` → checked against `admin_roles`

---

## 2. Seed your first admin

1. Create the admin account in **Supabase Dashboard → Authentication → Users
   → Add user** (email + password, *Auto Confirm User* ON).
2. Copy the new user's UUID, then run in SQL Editor:

```sql
insert into public.admin_roles (user_id, role)
values ('<ADMIN-USER-UUID>', 'super_admin');
```

Sign in at the admin console (`admin_web`) with that email/password. The
console verifies admin membership via the `is_current_admin()` RPC —
non-admin email accounts are rejected at sign-in and cannot write anything
through RLS.

---

## 3. Mobile demo sign-in

The mobile login and registration screens create a local session on the
current device after a valid mobile number is entered. No SMS, OTP, email, or
Supabase Auth request is made for mobile sign-in. This mode is intended only
for demonstrations and does not prove a user's identity.

The admin console remains separate: administrators must sign in with a
Supabase account that has an entry in `public.admin_roles`.

---

## 4. Configure the first serviceable location

In the admin console → **Serviceable locations → Add location**:

- Name, state, district, city
- **PIN codes** (comma separated) — the serviceability authority
- Delivery fee, minimum order value, estimated delivery time
- **Active** switch (suspend/resume delivery without deleting)

Then per location → **Shops & catalog** → tick which shops, categories and
products serve that area.

> Backend note: `check_serviceability` matches by PIN code in v1. The
> `serviceable_locations` table already carries `center_lat/center_lng`, and
> adding a PostGIS polygon column + a spatial check inside
> `check_serviceability` is a contained follow-up when polygon coverage is
> needed.

---

## 5. Build & run

**Customer app** (`VIPsMart/`):

```bash
flutter pub get
flutter run
```

Mobile demo authentication is local-only. Supabase configuration is used for
cloud-backed marketplace features, not mobile login.

**Admin console** (`admin_web/`):

```bash
flutter run -d chrome --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

The admin console is also deployed at
`https://tharunvip.github.io/VIPsMart/` by the repository's GitHub Actions
workflow after changes are pushed to `main`. Admin sign-in and cloud features
require a configured Supabase project.

---

## 6. Test checklist (per the spec)

| Scenario | Expected behaviour |
|---|---|
| Mobile demo login | Valid mobile number creates a local session without verification |
| Mobile demo registration | Local session proceeds to profile and delivery setup |
| Demo session restore | Session remains signed in after restarting the app |
| Demo sign-out | Local session is cleared |
| Admin login | Supabase account with an `admin_roles` row can access admin routes |
| Non-admin login | Supabase account without an `admin_roles` row is rejected |
| Location permission granted | GPS fix → reverse geocode → confirm → serviceability check |
| Permission denied | Manual location path offered; retry explanation |
| Permission permanently denied | "Open device settings" button |
| GPS off | "Turn on location services" button; manual path still works |
| Serviceable PIN | Home opens; only admin-enabled shops/products/categories shown; header shows location |
| Unserviceable PIN | "Sorry! VIPsMart is not available in your area yet." + Notify Me (saved to `delivery_area_requests`) |
| Admin deactivates a location | Location page → "Service is paused" screen; checkout blocked |
| Order from unavailable location | `create_order` RPC / RLS insert policy rejects server-side |
| Switch to another serviceable location | Header chip → location flow → catalog swaps to the new area |

---

## 7. Security summary

- RLS on every table; customers read/write **only their own** profile and
  addresses; serviceability data is read-only to customers.
- Admin authority = rows in `admin_roles`, checked in SQL
  (`is_current_admin()`), never trusted from Flutter.
- Orders: customers can only insert orders whose `payload.customerId` equals
  their own `auth.uid()` **and** whose `payload.deliveryPin` is currently
  serviceable; preferred path is the `create_order` RPC.
- Service-role keys and other private credentials belong only in the
  Supabase Dashboard or an appropriate secret manager, never in the app or git.
