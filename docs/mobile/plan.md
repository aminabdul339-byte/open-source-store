# Customer Mobile App — Development Plan

Status: M0 done, uncommitted (branch `feat/app`); next M1 Browse · Owner: TBD · Last updated: 2026-11-26

This plan covers the Flutter customer app for the storefront (shopping agent first, forwarding second). The approved UI lives on the design canvas: <https://claude.ai/artifact/M2V8Q8cLAH7faXGwiMQQ7V> (page "Shopping app v2"). The canvas notes next to each row are part of the spec.

## 1. Scope

In scope: everything a customer can do on the mobile storefront, rebuilt as a native app.

| Area | Screens (canvas boards) |
| --- | --- |
| Browse | Home (banners, categories, services), Categories, Search page (history), Search results (keyword / image), Product detail, SKU sheet, Share sheet, Shop |
| Buy | Cart, Checkout (Confirm Order, product remark), Payment (balance / Stripe), Top Up (amount → method → Stripe / bank transfer), Payment result |
| Me | Me tab, Purchase orders (list / detail), Forwarding (Warehouse + parcels, parcel detail, combine packages, pay shipping, shipment detail), Transaction history, Addresses (list / form / country picker), Favorites, Browsing history, Messages, Help center (home / search / article), Agreements, My account (change password / email, logout, delete account) |
| Auth | Sign in with email + password only (error / verified / password-reset banners, verify-your-email; no code login, no two-step verification), Register (+ verify-your-email), Forgot password (+ email sent), Reset password (from the email link, incl. invalid/expired) |
| Cross-cutting | Language & currency, deep links, loading skeletons, empty states, pull to refresh, infinite scroll |

Out of scope for v1: assistant chat (the storefront has no assistant UI either), push notifications (messages are pulled), tablet layouts, admin features.

Rule carried over from the design work: the app follows the website's mobile flow and the server's business rules. Anything app-only is listed in the canvas notes; nothing else is invented.

## 2. Repository layout

The app lives in this repo under `mobile/` (not `app/`: a root `app/` directory would make Next.js ignore `src/app/`).

```
mobile/
  lib/
    app/            # bootstrap, router, theme, flavors
    core/           # api client wrapper, auth/session, money, i18n, errors, storage
    shared/         # widgets: skeleton, empty state, list (refresh + load more), sheets, toasts, platform logo, image with fallback
    features/
      home/ categories/ search/ product/ shop/ cart/ checkout/ payment/ wallet/
      orders/ forwarding/ addresses/ favorites/ history/ messages/ help/ account/ auth/
    gen/            # generated API client (do not edit; not committed, generated from tool/openapi.json)
  assets/           # brand, platform logos, empty-state illustrations, fonts
    l10n/           # app translations: en.json, zh.json, … (12 locales by Flutter locale code, English source text as keys)
  tool/             # scripts: openapi codegen, l10n extract / check, asset sync
  test/ integration_test/
  pubspec.yaml  analysis_options.yaml  .fvmrc
```

Root changes when `mobile/` is added (same PR as the scaffold):

- `.gitignore`: `mobile/build/`, `mobile/.dart_tool/`, `mobile/ios/Pods/`, generated platform files.
- `eslint.config.mjs` and `.prettierignore`: ignore `mobile/`.
- `AGENTS.md`: add `mobile/` to the directory table, its commands and verification steps.
- CI: separate jobs with path filters (`mobile/**` vs. the rest), so web changes do not run Flutter and vice versa, except the OpenAPI drift check (see §5).

## 3. Tech stack

| Concern | Choice | Notes |
| --- | --- | --- |
| SDK | Flutter 3.47.9 (Dart 3.13.7), pinned with FVM in `mobile/.fvmrc` (global Flutter untouched; run `fvm flutter …`) | iOS 15+, Android 8 (API 26)+ |
| State | Riverpod 3 (flutter_riverpod + riverpod_generator) | `AsyncValue` per screen, mutations for submits (add to cart, pay); `ref.invalidate` after writes; no global mutable singletons |
| Routing | go_router + go_router_builder (typed routes) | One route table shared with deep links (`/product/...`, `/shop`, `/member-center/...`); 4 tabs via `StatefulShellRoute.indexedStack` (each tab keeps its stack and scroll); sign-in gate via `redirect` |
| HTTP | dio | Interceptors: Bearer token, `Accept-Language`, request id logging, 401 handling |
| API models / client | swagger_parser, generated from `/api/openapi.json` (OpenAPI 3.1.1) | Generates dio client + freezed / json_serializable models; confirm 3.1 output in M0 |
| Models | freezed + json_serializable | For app-side view models not covered by codegen |
| Secure storage | flutter_secure_storage | Session token only |
| Local storage | shared_preferences (`SharedPreferencesAsync` / `SharedPreferencesWithCache`) | Search history, language, currency, last tab. No database in v1; add drift only if structured local data appears |
| Images | cached_network_image | Shared placeholder/error widget (product + category fallbacks); decode size limits (`memCacheWidth`) |
| Image preview | photo_view (`PhotoViewGallery`) + Hero | Full screen, pinch zoom, swipe between images (site uses react-photo-view) |
| Carousel | Own `PageView` widget (autoplay, loop) + smooth_page_indicator | Home banners, product gallery (images + video). Not carousel_slider; built-in `CarouselView` lacks autoplay |
| Lists | `CupertinoSliverRefreshControl` with the canvas header (pull / release / refreshing) + infinite_scroll_pagination (v6, state held in Riverpod) | Base of the shared paginated list (§4); bouncing physics on both platforms, no refresh package. Not pull_to_refresh (unmaintained) |
| Skeletons | skeletonizer | Skeletons generated from the real layouts |
| Toast | flutter_easyloading (pure Dart, depends on flutter_spinkit) | Centered success / error / info toasts (`showSuccess` / `showError` / `showInfo`) and a loading HUD (`show` / `dismiss`) with `maskType: clear` to block taps while submitting / paying. Screens call only an `AppToast` helper (the one place that uses the package), so it can be replaced if it ever breaks on a Flutter upgrade. Custom style colors from the flavor config; the app differs from the site's top-center toasts on purpose |
| i18n | easy_localization (JSON, English source text as keys) + flutter_localizations | App-owned files in `assets/l10n/`, separate from the site's `messages/` (app copy differs). 12 locales incl. RTL `ar`; start locale = saved choice, else the device language if supported, else English (app-only: the website ignores the browser language); files use Flutter locale codes (`zh.json`), mapped to the API's `cn` only for `Accept-Language` / `/api/locale`. Named placeholders `{name}`. The API does not read `Accept-Language`: localized endpoints take `?locale=` (categories, announcements; site codes such as `cn`), and error `message`s are English. The app sends `Accept-Language` anyway (future-proof) and shows the server `message` as a fallback; see §10 for translating errors. See §9 for the key check |
| Deep links | app_links | iOS Universal Links / Android App Links on the site domain |
| Share | share_plus + url_launcher + `Clipboard` | Share sheet per canvas: WhatsApp / X / Facebook / Telegram via web share URLs (`wa.me`, `x.com/intent/post`, `facebook.com/sharer`, `t.me/share/url`), no platform SDKs; declare `LSApplicationQueriesSchemes` on iOS |
| Browser flows | flutter_custom_tabs / SFSafariViewController | Stripe Checkout, Google sign-in (until native), email links |
| WebView | webview_flutter | Turnstile widget only (§6) |
| Rich text | flutter_html (or flutter_widget_from_html) | Agreements, help articles (local JSON content) |
| Media | video_player (own minimal controls; chewie if needed), image_picker | Product video slide; image search, remark photos, transfer receipt |
| Icons / motion | flutter_svg, built-in animations | Tab icons are the canvas SVGs; the active-tab "pop" is a plain scale animation (no Lottie). Respect reduced motion |
| Crash / analytics | Sentry or Firebase Crashlytics (decide in M0) | No personal data in events |

Not used: GetX. It would cover routing, state, storage and i18n in one package, but relies on global service lookup (conflicts with the no-singleton rule), has weak nested-navigation / deep-link support, takes over `MaterialApp`, and concentrates maintenance risk in one package.

## 4. Architecture rules

- **Money**: amounts are integer minor units; currency always comes from the response (and `/api/locale`), never inferred. CNY reference prices convert with `roundHalfUp(cnyCents * unitsPerCnyE8 / unitsPerCnyScale)` from `GET /api/exchange-rates`; display only, never used to charge.
- **Server is authoritative**: prices, quotes, payable amounts, eligibility. The app shows previews from `POST /api/cart/preview` / `purchase-orders/preview` and shipping quotes; it never computes a charge.
- **Envelopes**: business JSON is `{ data, requestId }` / `{ error: { code, message, details }, requestId }`. One error mapper turns these into typed failures; show `message`, keep `requestId` in logs and in a "copy error id" action.
- **Idempotency**: reuse the same `Idempotency-Key` when retrying shipment creation and wallet payments; disable double taps; after a network timeout query the state instead of resubmitting.
- **Payments**: a Stripe success redirect is not proof of payment; show "Processing" and poll the session/status endpoint (site: every 2 s, up to 15 times). Bank transfer proof does not credit the wallet.
- **IDs**: keep internal IDs, display numbers (`PKG-`/`SHP-`/`PO-`) and remote IDs separate.
- **Lists**: one paginated list component: skeleton on first load, empty state with the site illustration, pull to refresh, infinite scroll with "Loading more…" / end line.
- **White label**: brand name, logo, colors, API base URL, bundle ids, associated domain and store metadata come from `lib/app/env.dart` (named API environments, brand values with per-brand overrides via `--dart-define` / flavors in M4), never hard-coded in widgets. Theme tokens mirror the canvas (red `#CF0C02`, orange `#FF6A00`/`#FF8A3D`, Poppins).
- **Sizing and text scaling**: the canvas artboards are 390 × 844. `core/theme/scale.dart` sets `Scale.factor = (screenWidth / 390).clamp(0.85, 1.0)` once in `MaterialApp.router(builder:)`; numbers are copied from the canvas with `.sp` (fonts, never below 12) or `.w` (spacing, widths, icon sizes). Narrow phones shrink, large phones keep the canvas sizes. Heights are not scaled: images and banners use `AspectRatio`, buttons / inputs / bars have fixed heights (touch targets ≥ 44), anything holding text has no fixed height, sheets are capped at a fraction of the screen height. System text size is respected up to 1.3× (`MediaQuery.withClampedTextScaling`). `.sp` / `.w` are used only inside `build()` (never in `static final` / `const`). Portrait only.
- **Navigation and data passing**:

  | Situation | Use |
  | --- | --- |
  | Open a page for something | ID in the path / query (`/product/:id`); the page loads its own data, so deep links and restore work. `extra` only as a placeholder while loading |
  | Pick and return (address, country, SKU, route sheet) | `await context.push<T>()` / `showModalBottomSheet<T>()` + `pop(value)` |
  | Same data on several pages or tabs (session, cart badge, balance, locale, currency) | One Riverpod provider that each page watches |
  | Data changed, other pages should update | `ref.invalidate(...)` on the related providers (e.g. after payment: orders, wallet, cart) |
  | Switch tab with a value | `context.go('/categories?cat=…')`; a small provider if the value must persist |
  | Status tabs inside a page | `provider(status)` per tab; invalidate the family after changes |
  | Sign-in gate | go_router `redirect` with `refreshListenable` on the session; `/login?from=…`, then `go(from)` |

  No event bus, no callbacks or `GlobalKey`s between pages: 401 handling, logout, locale changes and refreshes all go through providers.

## 5. API client and contract

- `tool/gen_api.sh` downloads `/api/openapi.json` from a local API Worker (`npm run dev:api`, `http://127.0.0.1:8787`) and runs swagger_parser into `mobile/lib/gen/`.
- Only the spec snapshot `mobile/tool/openapi.json` is committed; `lib/gen/` (~18 MB) is gitignored and generated with `OPENAPI_OFFLINE=1 tool/gen_api.sh` after clone, in CI, and when the snapshot changes.
- CI drift check: when `server/client-api/**` or customer routes change, download the spec from a local API Worker and fail if it differs from `mobile/tool/openapi.json`. This keeps the app and the API in the same PR.
- `tool/prepare_spec.dart` adapts the spec for generation only (English client names for the Chinese tags; flattens the two `allOf` schemas that redefine a property). Worth fixing server-side later: those `allOf` conflicts, and a discriminator / title on the cart group `oneOf`.
- Integration tests run against a local API Worker with a seeded D1 database (same pattern as `server/client-api/client-api.test.ts`), never against production.

## 6. Authentication

Follows `docs/architecture/client-api.md` ("Authentication & Sessions"):

1. Read `GET /api/security/public` to decide which methods to show (email, Google, Turnstile).
2. Email sign-up / sign-in via Better Auth endpoints; read the **signed** token from the `set-auth-token` response header and store it in secure storage. Send `Authorization: Bearer …` on every request, including image/PDF downloads.
3. 401 → clear the token and go to sign in (keep the intended route to resume). 403 → show the message, do not retry.
4. Email + password only. The server's two-factor plugin is not used by the app: customers cannot enable two-factor in the storefront today. If that changes, the app must add the two-step screen (it needs a cookie jar for the intermediate steps).
5. Turnstile: native apps do not bypass it. Render the Turnstile widget in a small WebView on the site domain and pass `X-Turnstile-Token`. Confirm the site key allows that domain.
6. Forgot password: `redirectTo` must be an HTTPS origin on the allowlist; use the site domain so the email link opens the app via Universal/App Links, then call `POST /api/auth/reset-password`.
7. Google: there is no native OAuth callback today (see §7, B2).

## 7. Backend / website work the app depends on

Each item is a separate, normal-sized PR in this repo with its own tests. The app milestone that needs it is in brackets.

| # | Work | Why | Needed by |
| --- | --- | --- | --- |
| B1 | Deep-link files: `public/.well-known/apple-app-site-association` and `assetlinks.json` (values from flavor config) | Shared product links and email links open the app | M4 (stub in M1) |
| B2 | Native Google sign-in: accept Google ID tokens from the app's iOS/Android client IDs (Better Auth social sign-in with `idToken`) | No native OAuth callback exists | Later (v1 ships email-only) |
| B3 | Account deletion: endpoint + rules (unpaid orders, parcels in warehouse, wallet balance, retained order records) | App Store / Google Play require in-app deletion | M3 |
| B4 | Public product preview metadata (title + main image only) for logged-out crawlers; add `twitter:card` | Shared links show a preview in WhatsApp / X | M4 |
| B5 | "Open in app" on the mobile website: Smart App Banner meta + Android banner | Website → app | M4 |
| B6 | Stripe success / cancel URLs that are app links (site domain paths) for orders, shipments and top-ups | Return to the app after Stripe | M2 |
| B7 | Referral: consume `invite_id` at registration (today it is stored in localStorage and never read) | Share links carry `invite_id` | Optional |
| B8 | Fix site data gaps found while designing: purchase order detail unit price / value-added fee show "-"; list shows "Paid" for any paid bill; shipment detail payment time / method / freight are placeholders | App shows the same data | M3 |
| B9 | Category images: move from the third-party host to R2; high-resolution platform logos | Reliability, sharp icons | M1 (images), M4 (logos) |
| B10 | Confirm search-history and "wallet without filters" are acceptable (app-only decisions on the canvas) | Product decisions | M1 / M3 |

## 8. Milestones

Sizes are relative (S ≈ a few days, M ≈ 1–2 weeks, L ≈ 2–3 weeks for one Flutter developer); refine after M0.

**M0 Foundation (M)**
Scaffold `mobile/` with flavors, theme tokens, fonts, assets sync, l10n setup (`assets/l10n/`, optionally seeded once from the site's `messages/*.json` for shared copy, then maintained separately) with extract / check scripts, generated API client, dio interceptors, error mapper, secure session, router + 4-tab shell with the animated tab bar (canvas SVG icons, scale pop), shared widgets (skeleton, empty state, paginated list, sheets, toast, image with fallback, platform logo), CI (analyze, test, build both platforms), root config changes from §2.
Auth screens are built here: Sign in, Register, Forgot password, Reset password, verify-your-email state, Turnstile WebView, sign-in gate that resumes the intended route.
Exit: app boots, registers / signs in with email against local API, shows an authenticated empty Me tab.

**M1 Browse (L)**
Home (language & currency sheets, banners, category grid, services), Categories, Search page + history, keyword and image search results, Product detail (gallery with video, SKU sheet, shop row rules, share sheet), Shop page, Agreements. Depends on B9.
Exit: a guest can find a product and reach the SKU sheet; sign-in gate where the API requires a session.

**M2 Buy (L)**
Cart (quantity dialog, platform logos), Checkout (remarks with photos, agreement, quote expiry), Payment (balance, Stripe in-app browser + polling), Top Up (amount, Stripe, bank transfer with receipt upload), results. Depends on B6.
Exit: end-to-end purchase on staging with Stripe test mode and wallet balance.

**M3 Me (L)**
Purchase orders list/detail, Forwarding (warehouse selection, combine packages with address and route sheets, pay shipping, shipment detail + tracking), Transaction history, Addresses + country picker, Favorites, Browsing history, Messages, Help center (local content), My account (password, email, logout, delete account). Depends on B3, B8.
Exit: every Me entry works with real data, loading / empty / error states included.

**M4 Release (M)**
Deep links (B1), sharing previews (B4), web → app banner (B5), app icons and splash per brand, store listings, privacy labels / data safety forms, crash reporting, accessibility pass (dynamic type, screen readers, RTL), performance pass (image decode sizes, list jank), TestFlight / Play internal testing, store review.

## 9. Testing and verification

- `flutter analyze` and `dart format --set-exit-if-changed` in CI.
- `tool/check_l10n.dart` in CI: every `'…'.tr()` key used in `lib/` exists in `assets/l10n/en.json`; the other 11 locales have every key with the same placeholder names; unused keys in `en.json` are reported as warnings. Keys must be string literals (no concatenation; dynamic values go through `namedArgs`). `tool/extract_l10n.dart` adds new keys to `en.json` and lists missing translations per locale.
- Unit tests: money conversion and formatting, error mapping, pagination state, search history, deep-link route parsing.
- Widget tests: shared widgets and each screen's loading / empty / error / data states.
- Golden tests for the design-system widgets (tab bar, cards, sheets) at 1x/3x, light theme, LTR and RTL, widths 320 / 390 / 430 and text scale 1.3.
- Integration tests (`integration_test/`) against a local API Worker with seeded data: sign in, search → product → cart → checkout → pay with balance, combine packages → pay shipping.
- Manual device matrix before each beta: small Android, mid Android, iPhone SE, recent iPhone.

## 10. Open decisions

1. ~~Google sign-in at launch~~: decided 2026-11-26, email-only first; Google (B2) later. The button is behind `kGoogleSignInAvailable = false`.
2. Account deletion rules (B3): block when there are unpaid orders / parcels in the warehouse / wallet balance, or allow with warnings?
3. Crash reporting vendor; analytics yes/no.
4. ~~OpenAPI generator~~: swagger_parser (§3); confirm its OpenAPI 3.1 output during M0.
5. App bundle ids, Apple Team ID, Android signing, store accounts per operator (white label).
6. Fix the site data gaps (B8) before the app, or show them as the site does?
7. ~~Error text language~~: decided 2026-11-26, the app shows the server `message` exactly as returned (no app-side translation). Only failures without a server message (network, timeout, unknown) use the app's translated fallback text.
