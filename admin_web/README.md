# VIPsMart Admin

Responsive Flutter Web operations console for VIPsMart. This is a standalone
Flutter project (`vipsmart_admin`) in the `Delivery_App` folder; it does not
import the mobile `vipsmart` package and can be opened, built, and tested on
its own.

The console opens at `/admin` and covers dashboard, orders, customers, delivery
and shop partners, catalog, promotions, coupons, delivery zones, transactions,
commissions, payouts, refunds, reviews, complaints, support, notifications,
reports, administrator roles, platform settings, and audit activity.

## Run

```powershell
cd admin_web
flutter pub get
flutter run -d chrome
```

Build a release bundle with:

```powershell
flutter build web
```

For GitHub Pages, the repository workflow builds with the project base path
and deploys to `https://tharunvip.github.io/VIPsMart/` after a push to `main`.
For the first deployment, set the repository's **Settings → Pages → Build and
deployment → Source** to **GitHub Actions**. The hosted console still requires
a configured Supabase project and an administrator account present in
`admin_roles`.
Offline preview is available only in debug builds; release builds require the
admin sign-in gate even when Supabase is unavailable.

## Marketplace responsibilities

Ownership is split by category, not by who is using the console:

- **Admin (non-food).** Owns groceries, vegetables, fruits, eggs, meat, and fish
  products, including price, stock, and availability. Admin accepts, progresses,
  assigns, or cancels non-food orders.
- **Shop Partner (food).** Owns the food menu and food availability, and accepts
  or cancels food orders. The admin console shows food orders and delivery
  status read-only, with **Override cancel** as the only food action. Admin
  never edits food menus or food availability.
- **Delivery Partner.** Accepts delivery jobs and updates the delivery status;
  those updates appear on the admin dashboard and order views.
- **Customer.** Sees shop-managed food availability and admin-managed non-food
  availability; unavailable products show `SOLD OUT` in the mobile app.

## Shared local store

The console uses the same local store contract as the mobile app: the
`MarketplaceStore` models, JSON shape, and `shared_preferences` key
`vipsmart_marketplace_v3`. Both stores start empty. Loading the new version
removes the previous v2 store and its seeded records. The source is mirrored
from `../VIPsMart/lib/data/marketplace_store.dart` and
`../VIPsMart/lib/data/mock_data.dart`; keep both copies in sync when models
change.

When the mobile app and admin console run against the same local storage
(same device/profile and web origin), product and order updates sync after a
reload. Separate devices, origins, or clean installs keep their own local copy.
There is no backend; users must create records before they appear in the
console. Unbacked management sections show empty states.

## Motion and interaction

The console keeps dashboards feeling alive without getting in the way of an
operator's work. Motion lives in `lib/ui/motion.dart` and uses only Flutter's
built-in animation primitives.

- Quieter tokens than the customer app: 80 ms instant, 120 ms micro, 200 ms
  standard, 260 ms page, 320 ms entrance, 650 ms progress.
- Dashboard sections and management panels fade-and-lift in with
  `StaggeredEntrance`, implemented as an `Interval` on one controller so no
  timers are left pending.
- Metrics count up with `AnimatedValueText` (it understands `₹8.42L` and
  `18,294`), chart bars grow once on open, and progress rows ease between
  values.
- Sidebar selection, status pills, badges, filters, and rows animate on
  hover/press. Page changes use `AdminPageTransitionsBuilder`.
- Every animation is a finite one-shot and settles immediately when the
  platform requests reduced motion via `MediaQuery.disableAnimations`.

## Layout

```text
lib/
  main.dart             Loads the shared store and starts the app
  admin_app.dart        Router, theme, shell, and console screens
  core/
    app_constants.dart  Brand name
  data/
    marketplace_store.dart  Mirrored shared store and order/product models
    mock_data.dart          Mirrored marketplace models
  ui/
    motion.dart         Admin motion tokens, reveals and value animations
test/
  admin_app_test.dart   Responsive console, ownership, and order-flow tests
```

## Validate

```powershell
flutter analyze
flutter test
flutter build web --release
```
