# Delivery App

Two independent Flutter projects live side by side:

| Folder | Package | Platform | Purpose |
| --- | --- | --- | --- |
| `VIPsMart/` | `vipsmart` | Mobile | Customer, Delivery Partner, and Shop Partner app |
| `admin_web/` | `vipsmart_admin` | Web | Responsive admin console for non-food catalog and all-order visibility |

## Run

Mobile app:

```powershell
cd VIPsMart
flutter pub get
flutter run
```

Admin console:

```powershell
cd admin_web
flutter pub get
flutter run -d chrome
```

The admin console is built and deployed to GitHub Pages by
`.github/workflows/deploy-admin.yml` whenever changes are pushed to `main`.
For the first deployment, set **Settings → Pages → Build and deployment →
Source** to **GitHub Actions** in the repository.
After the first successful deployment, it will be available at
`https://tharunvip.github.io/VIPsMart/`. The hosted console still uses the
configured Supabase project for administrator sign-in and cloud data; only
accounts granted the `admin_roles` database role can access admin routes.

## How they relate

The admin console is its own project and does not import the mobile package.
Both use the same local store contract (`MarketplaceStore`, storage key
`vipsmart_marketplace_v3`) and start without seeded marketplace records.
Changes are local to the current device/profile and do not sync through a
backend. Food menus and availability stay shop-managed; admin owns non-food
products and can only **Override cancel** a food order. See each project's
`README.md` for details.

## Motion

Both apps share a small, package-free motion language built on Flutter
animation primitives. Screens fade-and-lift into view, cards and buttons react
to press and hover, numbers count up, and statuses cross-fade. Everything is a
finite one-shot and settles instantly when the platform asks for reduced motion.
Tokens live in `VIPsMart/lib/shared/motion.dart` and `admin_web/lib/ui/motion.dart`;
the admin console uses slightly quicker, quieter timings than the customer app.

## Validate

```powershell
cd VIPsMart
flutter analyze
flutter test

cd ../admin_web
flutter analyze
flutter test
flutter build web --release
```
