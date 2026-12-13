# Engineering change log

Track **every meaningful change** here (not only version bumps).  
Keep newest entries at the top. Link PRs/commits when available.

---

## 2026-12-13 — v1.6.0: Play Store Readiness, Design Assets, UI Polish, Admin Fixes & Updater Cleanup

**Why:** Make AMAL Market Link completely ready for Google Play Store submission with branded Play Console graphics, Privacy Policy & Account Deletion compliance, zero Material 3 surface-tint/contrast issues, zero end-user tech-stack references, reliable admin tooling, and sanitized in-app update notes.

### Changes

1. **Play Store Assets & Compliance (`playstore/`, `lib/screens/privacy_policy_screen.dart`, `lib/screens/account_screen.dart`)**
   - Generated `playstore/icon-512x512.png` (512×512) and `playstore/feature-graphic-1024x500.png` (1024×500).
   - Authored `playstore/STORE_LISTING.md` and `playstore/PRIVACY_POLICY.md`.
   - Added in-app `PrivacyPolicyScreen` (wired from `AccountScreen` and `AuthScreen`) and in-app Account Deletion flow in `AccountScreen` Profile tab.
2. **Coloring, Contrast & Tech-Copy Cleanup (`lib/theme/app_theme.dart`, `lib/widgets/product_card.dart`, screens)**
   - Eliminated M3 purple/grey surface tints across `NavigationBar`, `SegmentedButton`, `Card`, `Dialog`, `BottomSheet`, `AppBar`, `Switch`, `Checkbox`, `Radio`, and `SnackBar`.
   - Wrapped `ProductCard` price/struck-price row in `Wrap` with crisp border to prevent narrow-screen overflow.
   - Removed all user-facing tech-stack copy (`Supabase`, `GitHub`, `on the server`, `tx ref`, `Play Store & AMAL releases`) and sanitized updater release notes via `sanitizeReleaseNotes()`.
3. **Admin & Order Reliability (`lib/services/order_api.dart`, `lib/services/admin_service.dart`, `lib/screens/admin/`, `lib/screens/seller/`)**
   - Added direct Supabase RLS fallback to `MobileOrderApi.listOrders()` and `MobileOrderApi.fetchOrder()`.
   - Added `AuthController.isRoleLoaded` guard to `AdminDashboardScreen`.
   - Fixed `DropdownButtonFormField` visual sync in `AdminOrdersTab`, `AdminSetupTab`, and `SetupScreen`.
   - Preserved slugs on product edit, synced `product_images` primary entry, and added camera/gallery photo uploads in Admin & Seller product forms.
4. **Tests (`test/playstore_readiness_test.dart`)**
   - Added 7 unit & widget tests verifying release-note sanitization, slug preservation, theme tint removal, role-loading guard, zero tech-stack copy, Privacy Policy screen, and Account Deletion dialog.

---

## 2026-12-05 — v1.5.0: In-App Updates (Google Play Core + GitHub Releases)

**Why:** Shoppers and admins need seamless updates whether they install AMAL Market Link from Google Play Store or via direct APK release.

### Changes

1. **Update Service (`lib/services/update_service.dart`)**
   - Uses Google Play Core (`in_app_update`) for flexible/immediate updates when installed via Google Play (never bypassing Play Store when installed from Play).
   - Falls back to GitHub Releases (`/releases/latest`) for sideloaded APKs with semantic version comparison and dismissed-version persistence.
2. **Update UI & Wiring (`lib/widgets/update_dialog.dart`)**
   - Automatic silent check on launch in `ShellScreen`.
   - Manual "Check for updates" tile with current version readout in `AccountScreen`.
3. **Tests & R8**
   - Added `test/update_service_test.dart` (SemVer parsing, GitHub asset selection, dismiss handling, dialog & up-to-date flows).
   - Added Play Core keep rules in `android/app/proguard-rules.pro`.

---

## 2026-12-05 — v1.4.0: Roadmap updates & Google Play Store signing readiness

**Why:** Deliver the requested AMAL marketplace mobile updates (image carousel, SEO hiding, multilingual UI, location delivery areas, recommendations, visual camera search, share links, seller dashboard auto-redirect, live alerts, Paystack public key) and prepare signed AAB/APK builds for Google Play Store submission.

### Changes

1. **Product detail & SEO cleanup (#14)**
   - Added 3.5-second auto-sliding `product_images` carousel with dot indicators, counter badge, and drag pause.
   - Filtered internal SEO/keyword metadata (`seo_title`, `seo_description`, `keywords`, `product_type`, etc.) out of public specifications.
2. **Multilingual, delivery areas & recommendations (#3, #5, #6, #13)**
   - Added `LocaleState` & `AppStrings` supporting English, Hausa, Yorùbá, and Igbo.
   - Added `DeliveryZonesState` with admin CRUD in `AdminSetupTab` and automatic checkout fee calculation.
   - Added `RecommendationState` tracking searches, views, and purchases for "Recommended for you".
3. **Visual search, public share links & seller portal (#1, #7, #8, #9)**
   - Added `VisualSearchScreen` (camera/gallery via `image_picker` with on-device dominant color analysis).
   - Added `showAmalShareSheet` and `SellerShopScreen` for public product and seller shop links.
   - Added `SellerDashboardScreen` and automatic login redirect for approved sellers.
   - Added `AlertsState` with Supabase Realtime subscription and live unread badge/banner.
4. **Google Play Store signing & AAB**
   - Generated 2048-bit RSA upload keystore (`amal-upload`), configured local `android/key.properties` (gitignored) and GitHub Actions signing secrets.
   - Enabled R8 code & resource shrinking (`proguard-rules.pro`, `res/raw/keep.xml`) in `android/app/build.gradle.kts`.
   - Updated `.github/workflows/release-apk.yml` to build and publish signed `amal-<tag>.aab` and `amal-<tag>.apk` with SHA-256 checksums.

---

## 2026-11-29 — v1.3.0: Admin dashboard and guided setup screens

**Why:** Administrators needed full mobile store management and first-time users needed guided onboarding for delivery zones, alerts, and admin access directly inside the Android app.

### Changes

1. **Admin role & service layer**
   - `lib/state/auth_state.dart`: added `isAdmin` check against `user_roles` (`role = 'admin'`) and founder email `AmalBrand.adminEmail`.
   - `lib/models/admin_models.dart` & `lib/services/admin_service.dart`: live Supabase admin service covering overview metrics, orders, products, categories, coupons, banners, flash sales, sellers & seller product reviews, customers, product reviews, payments/revenue/settlements, notification settings, marketplace settings, and audit logs.
2. **Native Admin Dashboard (`lib/screens/admin/`)**
   - `AdminDashboardScreen` with strict `isAdmin` access guard and 10 tabs: Overview, Orders, Products (+ `AdminProductFormScreen`), Categories, Promotions, Sellers, Customers, Reviews, Finance, and Setup.
3. **Guided Setup screens**
   - `lib/state/setup_state.dart`: persisted setup state (role, default Nigerian state/city/street, delivery method, alert toggles) with Supabase sync for signed-in users.
   - `lib/screens/setup_screen.dart`: 4-step guided setup wizard accessible from `WelcomeScreen`, `AccountScreen`, and Admin Setup.
   - `lib/screens/checkout_screen.dart`: pre-fills default delivery state, city, street, and delivery method from `SetupState`.
4. **Tests**
   - Extended `test/support/fakes.dart` with `FakeAdminService` and `isAdmin` support.
   - Added `test/admin_and_setup_test.dart` covering `SetupState`, `SetupScreen`, `AdminDashboardScreen` access guard and tabs, and `AccountScreen` admin entry.

---

## 2026-11-27 — Shopper accounts, server-validated checkout and order tracking

**Why:** The Flutter app was guest-only and WhatsApp-only, while the web app
already had accounts, saved addresses, server-priced orders, Paystack and
tracking. This brings the shopper side of the app to parity.

### Changes

1. **Accounts**
   - `lib/state/auth_state.dart`: Supabase email/password session controller
     with profile loading, sign-up, sign-in, password reset, profile update and
     sign-out.
   - `lib/screens/auth_screen.dart`: sign in, create account and forgot-password
     flows with Nigerian phone normalisation.

2. **Account screen**
   - Tabs for **Orders**, **Profile**, **Addresses** and **Alerts**; sign-out.
   - Orders list, editable profile, saved addresses (add, default, delete) and
     notifications with unread state.
   - Guests still see the brand header, support, delivery and about sections.

3. **Checkout**
   - Checkout is now gated on a signed-in account.
   - Payment methods: Paystack, WhatsApp confirmation and cash on delivery.
   - Totals, stock, delivery fee and coupons are recalculated on the server;
     the app only sends product ids, quantities and delivery details.
   - The cart is cleared only after the server has created the order.

4. **Order confirmation and tracking**
   - `lib/screens/order_detail_screen.dart`: status timeline, items, delivery
     details, totals, payment state, “Pay now with Paystack” and a re-check
     action that polls Paystack after returning from the browser.

5. **Mobile API in the web app**
   - Token-authenticated routes under `/api/public/mobile/`:
     `checkout`, `orders` and `orders/:reference` (read, `pay`, `confirm`).
   - `placeOrder` logic moved to `src/lib/checkout.server.ts` so web and mobile
     share exactly the same validation, pricing and coupon rules.
   - Also fixed a leftover `settings` reference in `seller.functions.ts` and
     the two `Link to="/"` type errors in the web app.

### Verification

- `flutter analyze` → no issues
- `flutter test` → 16 tests pass
- `flutter build apk --debug` → succeeds
- Web: `tsc --noEmit` → clean, `vite build` → succeeds
- Mobile API returns `401 {"error":"Sign in to continue."}` without a token

### Follow-ups

- [ ] Google sign-in on Android (needs OAuth deep links)
- [ ] Server-side review writing and multi-image gallery
- [ ] Saved-for-later and recently-viewed sync
- [ ] Seller and admin screens in the app

---

## 2026-11-24 — v1.1.0: compile fix, checkout and catalog completion

**Why:** A functionality review found the app did not compile against the locked
Supabase packages, the shop exposed only 48 of 735 products, delivery rates were
unused, and product variants/reviews/specs were parsed but never shown.

### Changes

1. **Compile / dependency fixes**
   - `lib/services/catalog_service.dart`: PostgREST filters stay on the filter
     builder; ordering/range/count moved to transform builders.
   - `lib/main.dart`: `Supabase.initialize(publishableKey: …)` (removed the
     deprecated `anonKey` argument).
   - Regenerated `pubspec.lock` with `flutter pub get`; removed unused `shimmer`.

2. **Catalog & shop**
   - Infinite-scroll pagination (`page`/`limit`), total count, request-guard for
     stale responses.
   - Price / minimum-rating / in-stock filter sheet; debounced search; search
     term sanitized for PostgREST grammar.
   - Related products and reviews queries added; review model in
     `lib/models/review.dart`.
   - Delivery fee no longer treats an empty city as a free zone.

3. **Product detail**
   - Color/size selection, quantity stepper capped at stock, specifications,
     flash countdown, video link, verified reviews and related products.
   - Fetch failure now offers a retry instead of a dead "not found" screen.

4. **Cart & checkout**
   - Variant-aware cart lines (`productId|color|size`), stock-capped quantities.
   - New `lib/screens/checkout_screen.dart`: contact + address form, delivery
     method and live fee, order summary, WhatsApp handoff, cart cleared only
     after a successful launch.
   - Cart shows variant labels, stock hints and routes to checkout.

5. **Home, account & branding**
   - Free-delivery chip opens a rates sheet; category icons mapped to Material
     icons; deals include flash/daily-deal flags.
   - Account lists delivery options and email support; about copy matches the
     WhatsApp checkout; welcome's second action opens the web shop.
   - Launcher label/app title set to **AMAL Market Link**; launcher icon replaced
     with the AMAL mark (legacy mipmaps + adaptive icon), plus a square in-app
     `assets/brand/amal-icon.png`.

6. **Tests**
   - `test/cart_state_test.dart` (variants, stock cap, persistence)
   - `test/product_model_test.dart` (payload parsing/fallbacks)
   - `test/screens_test.dart` (shell tabs, product detail, checkout validation)
   - `test/support/fakes.dart` (offline catalog fake)

7. **Release workflow / docs**
   - `flutter analyze --no-fatal-infos` + `flutter test` gates, concurrency,
     artifact upload, SHA-256 checksum, safer tag resolution.
   - Flutter pinned to `3.50.1`; Android Gradle Plugin bumped to `9.1.1`
     (minimum required by that Flutter release) and the Gradle wrapper to
     `9.5.0` (minimum recommended by that Flutter release).
   - README, CHANGELOG, ARCHITECTURE and RELEASE updated.

### Verification

- `flutter analyze` → no issues
- `flutter test` → 15 tests pass
- `flutter build apk --debug` → succeeds

### Follow-ups

- [ ] Create GitHub remote and push (repository has no remote yet)
- [ ] Add Play Store upload keystore secrets for production signing
- [ ] Auth (email/OTP) + server-side order rows + order history
- [ ] In-app payments beyond WhatsApp checkout
- [ ] iOS build target / deep links

---

## 2026-11-24 — Project bootstrap

**Why:** Port AMAL marketplace (https://amal-market-place.lovable.app) to a Flutter Android app with release-tagged APK automation and documented change tracking.

### Changes

1. **Repo init**
   - Created Flutter project `amal_marketplace` (`com.ahmadmarketlink.amal_marketplace`)
   - Added brand asset `assets/brand/amal-logo.png`
   - Initialized git repository with baseline docs

2. **App core**
   - Connected to live Supabase project `jwksdthoybvvtcgtwojr` (same backend as the Lovable web app)
   - Implemented screens: Welcome, Home, Shop, Product detail, Cart, Wishlist, Account, About
   - Local cart / wishlist via `shared_preferences`
   - WhatsApp order + support links from brand config
   - Theme: navy `#0F2A5C` + gold accent, DM Sans

3. **Release automation**
   - Added `.github/workflows/release-apk.yml`
   - Triggers on: GitHub Release `published`, push of `v*` tags, and manual `workflow_dispatch`
   - Outputs `amal-<tag>.apk` attached to the matching GitHub Release

4. **Documentation**
   - `README.md`, `CHANGELOG.md`, `docs/CHANGELOG.md`, `docs/RELEASE.md`, `docs/ARCHITECTURE.md`

### Files touched (high level)

- `lib/**` — Flutter app
- `android/**` — INTERNET permission, app label `AMAL`, optional release signing
- `.github/workflows/release-apk.yml`
- `docs/**`, `CHANGELOG.md`, `README.md`
