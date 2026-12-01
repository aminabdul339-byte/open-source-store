# Hiobuy customer app (Flutter)

Plan: `docs/mobile/plan.md`.

## Prerequisites

- [FVM](https://fvm.app). The SDK is pinned in `.fvmrc` (3.47.9). Always run `fvm flutter ...` / `fvm dart ...` from this folder; do not use a global Flutter.
- Xcode (iOS 15+) and Android SDK (minSdk 26).

## Run

```sh
fvm flutter pub get
fvm flutter run                          # local API (debug default)
fvm flutter run --dart-define=ENV=prod   # production API, locked for this build
```

No config files and no flags are needed normally. The API environment is resolved in `lib/app/env.dart`:

| Environment | API and site origin |
| --- | --- |
| `local` | `http://127.0.0.1:8787` (`npm run dev:api` at the repo root). On Android the emulator host `http://10.0.2.2:8787` is used automatically |
| `prod` | `https://store.demo.hiobuy.com` (same-origin like the website: the generated client paths start with `/api`, so requests go to `https://store.demo.hiobuy.com/api/...`) |

To add `staging`, append one `EnvPreset` in `environmentPresets` (https only). The app name is `Hiobuy` (`--dart-define=APP_NAME=...` overrides it).

Selection order:

1. `--dart-define=ENV=<name>` at compile time. An unknown name fails at startup; the in-app switcher is locked.
2. Debug / profile builds only: the environment picked in the in-app switcher (saved in prefs).
3. Default: `local` in debug / profile, `prod` in release.

One-off custom target: `--dart-define=API_BASE_URL=https://api.example.com --dart-define=SITE_ORIGIN=https://example.com` (both, not together with `ENV`; environment name `custom`, locked).

**Release safety:** a release build must resolve to `https://` API and site origins, otherwise the app throws at startup (so `ENV=local` or an http custom URL cannot ship).

**Sessions are per environment.** The token lives in secure storage under `session_token_<env>`, so a local token is never sent to prod, and switching back restores that environment's session. The old single `session_token` key is moved to `local` the first time it is found.

**In-app switcher (debug / profile only, never in release):** the Me tab ends with a muted line like `local · 127.0.0.1:8787 · v1.0.0+1`. Tap it to list the environments (with their API URLs), pick one, and the app restarts in-process (new `ProviderScope`: dio, session, router and caches reset, back to `/`) and shows a toast. When `ENV` / `API_BASE_URL` was set at compile time the sheet shows the environment as locked.

- A physical device needs your machine's LAN IP, which is not covered by the cleartext rules below: use `ENV=prod`, the simulator / emulator, or an https tunnel with `API_BASE_URL` + `SITE_ORIGIN`.
- `SITE_ORIGIN` is the website's origin. The app builds the links that server emails contain from it (`<SITE_ORIGIN>/login?verified=1`, `<SITE_ORIGIN>/auth/reset-password`) and loads the Turnstile widget with it as the page's base URL. The API only accepts a `callbackURL` / `redirectTo` on its own origin or one listed in `CLIENT_API_ORIGINS`, so it equals the API origin in every preset.

### VS Code

`.vscode/launch.json` (repo root) has "App (local API)" and "App (prod API)", both with `cwd: mobile`. The Dart extension must use the FVM SDK: in your own (user or workspace) settings add `"dart.flutterSdkPath": "mobile/.fvm/flutter_sdk"`, or run `fvm use` in `mobile/` and let the extension pick it up.

### Release builds

No flags are needed (the release default is `prod`; the checks above apply):

```sh
fvm flutter build ipa
fvm flutter build appbundle
# optionally: --obfuscate --split-debug-info=build/symbols
```

## Local API over plain http

Only debug builds may talk http, and only to local addresses:

- Android: `android/app/src/debug/` adds a network security config that allows cleartext for `10.0.2.2`, `127.0.0.1` and `localhost`. It lives in the debug source set, so release builds keep Android's default (no cleartext).
- iOS: `Info.plist` sets `NSAppTransportSecurity > NSAllowsLocalNetworking` (local addresses only, App Store safe). `NSAllowsArbitraryLoads` is not set. A LAN IP such as `192.168.x.x` is not covered by either rule; use the simulator / emulator, or an https tunnel, for a physical device.

## API client codegen

`lib/gen/` is generated from the API's OpenAPI spec by swagger_parser (dio + retrofit + freezed). Do not edit it. It is **not committed** (about 18 MB): after cloning, or whenever `tool/openapi.json` changes, run `OPENAPI_OFFLINE=1 tool/gen_api.sh` before building. Only the spec snapshot `tool/openapi.json` is versioned.

```sh
npm run dev:api            # repo root, terminal 1: local API on 127.0.0.1:8787
tool/gen_api.sh            # terminal 2: downloads the spec, regenerates lib/gen
```

`tool/gen_api.sh [spec-url]` (or `OPENAPI_URL`; `DART_CMD=dart` replaces the default `fvm dart` where the SDK is already on PATH, as in CI) downloads the spec into `tool/openapi.json` (the committed snapshot), runs `tool/prepare_spec.dart` (see the script header: English client names for the spec's Chinese tags, flattens `allOf` schemas that redefine a property), then swagger_parser and build_runner. `OPENAPI_OFFLINE=1 tool/gen_api.sh` regenerates from the snapshot without a running API. Config: `swagger_parser.yaml`.

## Other codegen

```sh
fvm dart run build_runner build -d
```

## Check

```sh
fvm dart format --output=none --set-exit-if-changed lib test tool
fvm flutter analyze
fvm dart run tool/check_l10n.dart
fvm flutter test
```

## Translations

Copy lives in `assets/l10n/<locale>.json` (flat, English source keys, `en` plus 11 locales, insertion order, 2-space indent). Use `'Key'.tr()` / `.plural()` with **string literals**; dynamic values go through `namedArgs`.

- `dart run tool/check_l10n.dart` (CI, exit 1 on errors): every key used in `lib/` exists in `en.json`; every locale has every `en.json` key with the same `{placeholder}` names; files are valid JSON without duplicate keys. Warnings (exit 0): unused `en.json` keys, keys only present in another locale, `.tr()` calls whose key is not a literal.
- It reads keys from string literals before `.tr(` / `.plural(` (also across lines, adjacent literals, `(a ? 'x' : 'y').tr()`, and inside `${...}`), and from top level `tr('…')`. For keys that are not literals at the call site (for example `fallbackKey.tr()` in `lib/core/api/api_failure.dart`) list them in a comment, anywhere in `lib/`, within three lines above the call: `// l10n-keys: "Key one", "Key two"` (JSON-quoted).
- `dart run tool/extract_l10n.dart [--dry-run]` appends keys used in code but missing from `en.json` (value = key), then prints, per locale, the keys still needing a translation. It never writes translations itself: add real ones to the 11 other files by hand or through your translation workflow.
- The parsing logic is unit-tested in `test/tool/`.

## CI

`.github/workflows/mobile.yml` runs on pull requests and pushes to `main` that touch `mobile/**`, the workflow, `server/client-api/**` or `server/index.ts`, and on manual dispatch:

- `check` (Linux): `pub get`, format check, `OPENAPI_OFFLINE=1 tool/gen_api.sh` (with `DART_CMD=dart`; the script defaults to `fvm dart` for local use), `flutter analyze`, `tool/check_l10n.dart`, `flutter test` (goldens use alchemist's CI mode, identical on every OS), `flutter build apk --debug` (no flags). The Flutter version comes from `.fvmrc`.
- `ios-build` (macOS): `flutter build ios --debug --no-codesign`, only on push to `main` or manual dispatch.
- `spec-drift`: when the API files (or the snapshot) change, boots the API locally with `wrangler dev` using a throwaway random `BETTER_AUTH_SECRET` and a copy of `wrangler.jsonc` without the remote Workers AI binding, downloads `/api/openapi.json`, formats it with `tool/format_spec.dart` and fails if it differs from `tool/openapi.json`. Fix: run `tool/gen_api.sh` against `npm run dev:api` and commit the snapshot.

`test/core/api/live_api_smoke_test.dart` talks to a real local API and is skipped unless you run it with the API up:

```sh
API_SMOKE=1 fvm flutter test test/core/api/live_api_smoke_test.dart
```

## Sign-in screens and Turnstile

Email + password only (no code login, no two-step verification; "Continue with Google" stays hidden until the native flow exists, see `lib/features/auth/google_sign_in.dart`). Auth calls are in `lib/features/auth/data/auth_repository.dart`; `GET /api/security/public` decides whether the Turnstile box shows (`securityConfigProvider`).

Turnstile renders in a WebView (`lib/features/auth/widgets/turnstile_field.dart`) loaded with `baseUrl` = the environment's site origin, because the widget checks the page hostname against the site key's allowed hostnames:

- In production the Turnstile site key's hostname list must include the environment's site origin host (the same key the website uses already satisfies this when the site and the app share a domain).
- Locally Turnstile is off unless configured. To test the box, set Cloudflare's always-pass test pair in `.dev.vars` (repo root): `TURNSTILE_SITE_KEY=1x00000000000000000000AA`, `TURNSTILE_SECRET_KEY=1x0000000000000000000000000000000AA`. The test key accepts any hostname.
- If the widget cannot load (offline, key rejected) the screen shows "The security check couldn't load" with a retry; the submit button stays disabled until a token arrives.

Local accounts: sign-up emails are not sent; read them from `GET /api/dev/mailbox?email=<address>` (non-production only) and open the `url` to verify the address.
