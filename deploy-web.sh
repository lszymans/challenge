#!/usr/bin/env bash
# Builds the web app with env.hosted.env and publishes it to Firebase Hosting.
# Usage: ./deploy-web.sh <firebase-project-id>
set -euo pipefail

cd "$(dirname "$0")"

PROJECT="${1:?Usage: ./deploy-web.sh <firebase-project-id>}"

if [[ ! -f env.hosted.env ]]; then
  echo "env.hosted.env is missing. Copy env.hosted.env.example and fill it in." >&2
  exit 1
fi
if grep -v '^[[:space:]]*#' env.hosted.env |
  grep -qE 'sb_secret_|SECRET|SERVICE_ROLE|ANTHROPIC|PASSWORD|eyJ|127\.0\.0\.1|localhost|replace_me'; then
  echo "env.hosted.env holds a secret, a legacy key, a local address or a placeholder." >&2
  exit 1
fi

# The app bundles ./env.env, so it is swapped for the build and restored afterwards.
BACKUP="$(mktemp)"
HAD_ENV=false
if [[ -f env.env ]]; then
  cp env.env "$BACKUP"
  HAD_ENV=true
fi
restore() {
  if [[ "$HAD_ENV" == true ]]; then cp "$BACKUP" env.env; else rm -f env.env; fi
  rm -f "$BACKUP"
}
trap restore EXIT

cp env.hosted.env env.env
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
fvm flutter build web --release -t lib/main_prod.dart

firebase deploy --only hosting --project "$PROJECT"
