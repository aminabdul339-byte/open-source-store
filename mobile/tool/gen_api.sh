#!/usr/bin/env bash
# Regenerates lib/gen from the API Worker's OpenAPI spec.
#
#   tool/gen_api.sh [spec-url]
#
# The spec URL defaults to http://127.0.0.1:8787/api/openapi.json (start the
# API with `npm run dev:api` from the repo root) and can be overridden with the
# first argument or the OPENAPI_URL env var. The downloaded spec is committed
# as tool/openapi.json (pretty-printed so diffs stay readable). Set
# OPENAPI_OFFLINE=1 to skip the download and regenerate from the snapshot.
#
# Tool commands default to FVM (`fvm dart`, the pinned SDK).
# CI, where the SDK is already on PATH, overrides them:
#   DART_CMD=dart OPENAPI_OFFLINE=1 tool/gen_api.sh
# (The script only runs Dart; run `flutter pub get` first.)
set -euo pipefail

# Word-split on purpose: the default is two words.
read -r -a DART <<<"${DART_CMD:-fvm dart}"

cd "$(dirname "${BASH_SOURCE[0]}")/.."

url="${1:-${OPENAPI_URL:-http://127.0.0.1:8787/api/openapi.json}}"
spec="tool/openapi.json"

if [[ "${OPENAPI_OFFLINE:-0}" != "1" ]]; then
  tmp="$(mktemp)"
  trap 'rm -f "$tmp"' EXIT
  echo "Downloading $url"
  curl --fail --silent --show-error --max-time 60 "$url" -o "$tmp"
  "${DART[@]}" run tool/format_spec.dart "$tmp" "$spec"
fi

# swagger_parser reads a prepared copy (see tool/prepare_spec.dart).
mkdir -p build
"${DART[@]}" run tool/prepare_spec.dart "$spec" build/openapi.generation.json

rm -rf lib/gen
"${DART[@]}" run swagger_parser
"${DART[@]}" run build_runner build
