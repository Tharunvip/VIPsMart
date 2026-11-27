# VIPsMart

VIPsMart is a Flutter delivery app for customers, delivery partners, and food
shops. Login and registration use local demo accounts; no OTP, email, or
third-party authentication verification is sent. Marketplace records are
created by users and stored locally. Payments, delivery dispatch, payouts,
document review, and live maps are not connected to a backend.
The project folder is `VIPsMart`, and its Dart package identifier is `vipsmart`.

## Run the apps

This repository holds two independent Flutter projects:

- `VIPsMart/` — the mobile app (`vipsmart`).
- `admin_web/` — the responsive admin web console (`vipsmart_admin`).

Install the Flutter stable SDK. Run the mobile app from `VIPsMart/`:

```powershell
cd VIPsMart
flutter pub get
flutter run
```

Run the admin web console from the sibling `admin_web/` project:

```powershell
cd admin_web
flutter pub get
flutter run -d chrome
```

The admin console always opens the VIPsMart control center at `/admin`; it does
not read or depend on the mobile role-selection state. It uses its own
`pubspec.yaml`, `web/` host, and test suite, and does not import the mobile
package. Admin routes cover dashboard, orders, customers, delivery and shop
partners, catalog, promotions, coupons, delivery zones, transactions,
commissions, payouts, refunds, reviews, complaints, support, notifications,
reports, administrator roles, platform settings, and audit activity.

The admin console starts with empty records for features without a connected
data source. Search, filters, sorting, pagination, and marketplace order and
product updates work against the local store. Announcement previews are saved
locally only; no push, email, or SMS is sent.

The app stores demo sign-in state, onboarding preferences, role-specific
profile details, and the theme with `shared_preferences`. Enter a valid mobile
number to sign in or start registration directly; no verification code or email
is required. Demo accounts are stored on the current device only and do not
create a Supabase account. Addresses can be entered manually or filled from
the device's current location after permission is granted. To switch roles,
open **Profile → Settings → Switch Account / Switch Role** and sign in with
any valid mobile number.

```powershell
flutter run
```

This authentication flow is for demos only and does not verify ownership of
the mobile number.

## Marketplace responsibilities

Ownership is split by category, not by who is using the console:

- **Shop Partner (food only).** Owns the food menu and food availability, the
  shop listing (name, cuisine, location, hours), and the food orders placed with
  the shop. The shop accepts or cancels its own food orders and marks dishes
  available or `SOLD OUT`.
- **Admin (non-food).** Owns groceries, vegetables, fruits, eggs, meat, and fish
  products, including price, stock, and availability. Admin accepts, progresses,
  or cancels non-food orders.
- **Admin visibility.** Admin sees every food order and every delivery-status
  update from shop partners and delivery partners. Food orders are read-only to
  admin except for an **Override cancel**; admin never edits food menus or food
  availability.
- **Delivery Partner.** Accepts delivery jobs and updates the delivery status.
  Those updates appear on the admin dashboard, the customer's tracking screen,
  and the shop's order view.
- **Customer.** Sees shop-managed food availability and admin-managed non-food
  availability. Unavailable products show `SOLD OUT` and cannot be added to the
  cart.

The mobile app and admin console share a persisted local store contract
(`MarketplaceStore`, `shared_preferences` key `vipsmart_marketplace_v3`). Both
stores start empty; loading removes the previous v2 store to remove its seeded
records.
`admin_web/` carries a mirrored copy of the store models, JSON shape, and
storage key so both projects stay independent while reading the same data when
they run against the same local storage. When both run on the same
device/profile and origin, product and order changes sync through the store;
separate devices, web origins, or clean installs keep their own local copy, and
a separate app instance picks up changes after it reloads. There is still no
backend.

## Project layout

```text
lib/
  core/                 Brand constants, app state, theme and guarded routing
  data/                 Marketplace models and the shared empty MarketplaceStore
  features/
    auth_role/          Splash, onboarding, role choice and registration
    dashboard/          Role-specific dashboards and navigable feature screens
  shared/               Reusable images, cards, buttons, status widgets and motion
test/
  widget_test.dart      Startup, ownership, availability and mobile flow tests
```

The admin console lives outside this package in `../admin_web/`:

```text
admin_web/
  lib/main.dart         Entry point that loads the shared local store
  lib/admin_app.dart    Responsive web operations console
  lib/ui/motion.dart    Admin motion tokens, reveals and value animations
  lib/core/             Console brand constants
  lib/data/             Mirrored MarketplaceStore models
  test/                 Admin console widget tests
```

## Packages

- `go_router` for role-aware navigation
- `shared_preferences` for local settings, account selection and marketplace data
- `google_fonts` for Poppins and Inter typography
- `cached_network_image` for remote food imagery with local placeholders
- `flutter_launcher_icons` to generate platform icons from
  `web/icons/Delivery Rider Icon.png`

Regenerate the launcher icons after changing the source image:

```powershell
dart run flutter_launcher_icons
```

## Current limitations

- Configure Supabase Authentication providers for the sign-in methods the app
  offers. Without the matching provider configuration, sign-in is unavailable.
- Marketplace items and orders are stored locally on the current device/profile;
  they do not sync across devices and are not sent to a server.
- Payment processing, delivery dispatch and mapping, notifications, support,
  payouts, and document verification are not implemented. Related screens show
  empty or unavailable states rather than fabricated records.

## Motion and interaction

Motion lives in `lib/shared/motion.dart` and is built only from Flutter's
animation primitives — no animation packages or extra assets.

- A small token scale keeps timing consistent: 90 ms for instant feedback,
  150 ms for micro-interactions, 240 ms for standard state changes, 300 ms for
  page transitions, 360 ms for entrances, and 750 ms for progress.
- Entrances use `StaggeredEntrance`, which applies a delay as an `Interval` on a
  single controller (never `Future.delayed`), so tests and navigation never end
  with a pending timer.
- Screens reveal content with a short fade-and-lift, cards and buttons use a
  weighted `PressScale`, status changes cross-fade, prices count up, and charts
  and progress bars ease into place.
- Page-to-page movement uses `SoftPageTransitionsBuilder` from
  `lib/core/app_theme.dart`.
- All effects are finite one-shots. Nothing loops in the background, and
  reduced motion is honoured: when the platform reports
  `MediaQuery.disableAnimations`, animations settle immediately.

## Validate

Run the checks in each project:

```powershell
cd VIPsMart
flutter analyze
flutter test

cd ../admin_web
flutter analyze
flutter test
```
