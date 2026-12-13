# Changelog

All notable versioned releases of the AMAL Flutter Android app.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0/).

## [1.6.0] — 2026-12-13

### Added

- **Google Play Store Assets & Compliance Kit (`playstore/`)**:
  - `playstore/icon-512x512.png` (512×512 PNG) and `playstore/feature-graphic-1024x500.png` (1024×500 PNG)
  - `playstore/STORE_LISTING.md` (copy-paste Play Console descriptions, Data Safety, Content Rating, App Access, SHA-256 fingerprint, Release Notes)
  - `playstore/PRIVACY_POLICY.md` and in-app `PrivacyPolicyScreen` accessible from `AccountScreen` and `AuthScreen`
  - In-app **Account Deletion** flow (`Account → Profile → Delete account`) complying with Google Play's account deletion requirement
- **Direct Phone Photo Uploads** (Camera & Gallery via `image_picker`) in `AdminProductFormScreen` and `SellerDashboardScreen`

### Changed

- Hardened `AmalTheme.light()` with explicit `surfaceTintColor: Colors.transparent` and AMAL Navy/Gold/Ink contrast across `NavigationBar`, `SegmentedButton`, `Switch`, `Checkbox`, `Radio`, `TabBar`, `Dialog`, `BottomSheet`, `SnackBar`, and `ProductCard`
- Removed all end-user-facing tech-stack references across auth, setup, checkout, admin, account, and updater copy
- Sanitized release notes in `AmalUpdateService` (`sanitizeReleaseNotes`) to strip Markdown headings, PR URLs, author handles, and internal jargon
- Version bumped to `1.6.0+7`

### Fixed

- Fixed stuck `DropdownButtonFormField` state sync in `AdminOrdersTab`, `AdminSetupTab`, and `SetupScreen` using `ValueKey`
- Added direct Supabase RLS fallback to `MobileOrderApi.listOrders()` and `MobileOrderApi.fetchOrder()` so admin order details and customer order history load reliably
- Fixed `AdminDashboardScreen` race condition on entry by waiting for `AuthController.isRoleLoaded` before showing the non-admin screen
- Fixed `AdminProductDraft` overwriting existing product slugs on edit and added `product_images` primary gallery sync in `AdminService.saveProduct()`

[1.6.0]: https://github.com/Icedmist/amal-marketplace/releases/tag/v1.6.0

## [1.5.0] — 2026-12-05

### Added

- **In-App Updates** (`lib/services/update_service.dart`, `lib/widgets/update_dialog.dart`):
  - Native **Google Play Core In-App Updates** (`in_app_update`: flexible & immediate update flows) when installed from Google Play Store
  - Automatic **GitHub Releases** fallback check for direct-download Android APK installs, respecting dismissed versions
  - Automatic silent check on app launch (`ShellScreen`) and manual **Check for updates** option in `AccountScreen` showing the current installed version (`package_info_plus`)

### Changed

- Added Play Core ProGuard keep rules in `android/app/proguard-rules.pro`
- Version bumped to `1.5.0+6`

[1.5.0]: https://github.com/Icedmist/amal-marketplace/releases/tag/v1.5.0

## [1.4.0] — 2026-12-05

### Added

- **Auto-sliding product image gallery (3.5s)** on product detail screens (`product_images` carousel with dot indicators, counter badge, and drag-to-pause)
- **Multilingual support** (`LocaleState` + `AppStrings`) with live language switcher for **English, Hausa, Yorùbá, and Igbo**
- **Location-based delivery areas & admin-set fees** (`DeliveryZonesState` + Admin Setup → Delivery Areas & Fees editor) automatically calculating shipping fees at checkout
- **Smart recommendation engine** (`RecommendationState`) ranking personalized "Recommended for you" picks from searches, views, and purchases
- **Camera & photo visual search** (`VisualSearchScreen` via `image_picker`) detecting dominant product tones on-device and matching live catalog products
- **Public shareable links** (`showAmalShareSheet`) for every product and seller shop (Copy Link, WhatsApp, Facebook, X, SMS) plus public `SellerShopScreen`
- **Native Seller Portal & auto-redirect** (`SellerDashboardScreen`): approved sellers are sent straight to their dashboard on sign-in to list/edit products and share their shop link
- **Live in-app notification alerts** (`AlertsState`) with Supabase Realtime subscription, live alert banner, and unread badge on Account tab
- Configured live Paystack public key (`AmalBrand.paystackPublicKey`); secret key kept strictly server-side
- Google Play Store release readiness: configured production upload keystore signing, R8 code/resource shrinking (`proguard-rules.pro` + `res/raw/keep.xml`), and automated signed `.aab` + `.apk` GitHub Releases

### Fixed

- Completely hid raw internal SEO/keyword metadata (`seo_title`, `seo_description`, `keywords`, `product_type`) from public product specifications
- Fixed selected product variant & chip contrast (white text and checkmarks on dark navy) and added circular color swatch previews on Color variant chips

### Changed

- Version bumped to `1.4.0+5`

[1.4.0]: https://github.com/Icedmist/amal-marketplace/releases/tag/v1.4.0

## [1.3.0] — 2026-11-29

### Added

- Native Admin Dashboard (`lib/screens/admin/`) gated on Supabase admin role (`user_roles` + founder rule):
  - **Overview**: monthly revenue & MoM delta, store KPIs, low/out-of-stock quick restock, best sellers, and recent orders
  - **Orders**: search, order/payment status filters, live status updates, mark-as-paid action, and Call/WhatsApp customer shortcuts
  - **Products**: full create/edit/archive/delete, quick stock adjustment, variants, media URL preview, and merchandising flags
  - **Categories**: create, edit, sort order, visibility toggle, and delete with product count warning
  - **Promotions**: full management of Coupons, Homepage Banners, and Flash Sales
  - **Sellers**: approve, suspend, or reject seller registrations and moderate seller-submitted products
  - **Customers & Reviews**: customer directory with total spend/order metrics and review moderation
  - **Finance**: monthly revenue breakdown, Paystack verification log, AMAL commission summary, and seller settlements view
  - **Store Setup**: interactive Store Setup Checklist, live Notification Settings editor (`notification_settings`), marketplace commission rules overview, and Admin Audit Log
- Guided multi-step App Setup screens (`lib/screens/setup_screen.dart`, `lib/state/setup_state.dart`) for role selection (Shopper or Admin), default Nigerian delivery state/city with free-delivery zone chips, alert preferences, and Supabase sync
- Checkout pre-fills saved setup location and delivery method; Account screen displays an Admin Dashboard launch banner for administrators and an "App setup & preferences" shortcut

### Changed

- `WelcomeScreen` now highlights the guided "Set up AMAL app" flow alongside "Continue as Guest" and "Visit web shop"
- Version bumped to `1.3.0+4`

[1.3.0]: https://github.com/Icedmist/amal-marketplace/releases/tag/v1.3.0

## [1.2.0] — 2026-11-27

### Added

- Shopper accounts via Supabase email/password (`lib/state/auth_state.dart`, `lib/screens/auth_screen.dart`) with sign-up, sign-in, password reset, and Nigerian phone normalization
- Account screen tabs for Orders, Profile, Saved Addresses (add/default/delete), and Alerts with unread indicators
- Server-validated checkout via `MobileOrderApi` (`/api/public/mobile/`) supporting Paystack, WhatsApp confirmation, and Cash on Delivery
- Order confirmation and tracking screen (`lib/screens/order_detail_screen.dart`) with status timeline, payment status, Paystack checkout launcher, and payment re-check action

### Changed

- Checkout now requires a signed-in shopper account and clears cart only after server order creation
- Version bumped to `1.2.0+3`

[1.2.0]: https://github.com/Icedmist/amal-marketplace/releases/tag/v1.2.0

## [1.1.0] — 2026-11-24

### Added

- Delivery-aware checkout screen: customer details, state/city/address,
  delivery method, live fee and total, then a complete WhatsApp order summary
- Shop pagination with infinite scroll (all 735+ products are reachable) plus
  price, rating and in-stock filters and debounced search
- Product variants (color/size), quantity stepper, specifications, flash-sale
  countdown, product video link, verified reviews and related products
- Cart lines are variant-aware and quantity is capped at available stock
- Review model and catalog queries (`reviews`, related products)
- Home free-delivery-zone sheet with published rates
- Widget, cart, and model tests covering the new flows

### Changed

- Upgraded `supabase_flutter` API usage (`publishableKey`, typed PostgREST
  builders) so the project compiles with the locked dependency set
- Product cards show an out-of-stock badge; account screen lists delivery
  options and email support
- Branded launcher icon (AMAL mark) with an Android adaptive icon, plus a
  square `amal-icon.png` used in the app header, welcome and account screens
- Android launcher label and app title are now **AMAL Market Link**
- Welcome screen's second action opens the live web shop instead of duplicating
  guest entry
- Catalog search sanitizes PostgREST control characters
- Delivery fee no longer treats an empty city as a free zone
- Release CI pins Flutter `3.50.1` and uses Android Gradle Plugin `9.1.1`
  with Gradle `9.5.0`
- Version bumped to `1.1.0+2`; removed the unused `shimmer` dependency

### Fixed

- Compile errors in `CatalogService` caused by assigning PostgREST transform
  builders to filter-builder variables
- Home "Free delivery zones" chip was a no-op
- Category tiles rendered raw icon names such as `Tv`/`Smartphone` instead of icons

### Documentation

- Updated README, architecture, release guide and engineering log
- Release workflow now gates on `flutter analyze` and `flutter test`,
  and uploads a SHA-256 checksum next to the APK

[1.1.0]: https://github.com/Icedmist/amal-marketplace/releases/tag/v1.1.0

## [1.0.0] — 2026-11-24

### Added

- Flutter Android app for AMAL — Ahmad Market Link
- Live Supabase catalog (home, shop, product detail)
- Local cart & wishlist with WhatsApp checkout
- GitHub Actions workflow: each GitHub Release / `v*` tag builds and attaches `amal-<tag>.apk`
- Documentation: architecture, release process, and per-change engineering log

[1.0.0]: https://github.com/Icedmist/amal-marketplace/releases/tag/v1.0.0
