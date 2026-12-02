#!/usr/bin/env bash
# Applies all migrations and seed data, and deploys all Edge Functions, to the linked
# development Supabase project. Assumes the Supabase CLI is installed, authenticated and
# linked (`supabase link --project-ref <ref>`).
#
# Safety: it never resets the remote database. If the remote already has migrations applied,
# it stops unless --force is given (then it only pushes pending migrations, non-destructively).
set -euo pipefail

cd "$(dirname "$0")/.."

FORCE=false
[[ "${1:-}" == "--force" ]] && FORCE=true

echo "Checking remote migration history..."
REMOTE_APPLIED=$(supabase migration list --linked 2>/dev/null \
  | awk -F'|' 'NR>2 && $2 ~ /[0-9]/ {count++} END {print count+0}')

if [[ "$REMOTE_APPLIED" -gt 0 && "$FORCE" != true ]]; then
  echo "The linked project already has $REMOTE_APPLIED migration(s) applied."
  echo "This script is meant for a new, empty project. Re-run with --force to push only"
  echo "pending migrations (nothing is deleted)."
  exit 1
fi

echo "Pushing migrations and seed data..."
supabase db push --linked --include-seed --yes

if [[ -d supabase/functions ]] && compgen -G "supabase/functions/*/index.ts" > /dev/null; then
  echo "Deploying Edge Functions..."
  supabase functions deploy
  if [[ -f supabase/functions/.env ]]; then
    supabase secrets set --env-file supabase/functions/.env
  else
    echo "No supabase/functions/.env: AI help stays disabled."
  fi
else
  echo "No Edge Functions to deploy."
fi

echo "Seeding staff accounts (reads supabase/.env.local)..."
./supabase/seed-users.sh

echo "Done. Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY in env.env to the project's values."
echo "Also turn off sign-up for the project (see README)."
