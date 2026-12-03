#!/usr/bin/env bash
# Applies all migrations and seed data, and deploys all Edge Functions, to the linked
# development Supabase project. Assumes the Supabase CLI is installed, authenticated and
# linked (`supabase link --project-ref <ref>`).
#
# Safety: it never resets the remote database. If the remote already has migrations applied,
# it stops unless --force is given (then it only pushes pending migrations, non-destructively).
set -euo pipefail

cd "$(dirname "$0")/.."

# Stop before changing the remote if accounts would be seeded into a different project.
REF=$(cat supabase/.temp/project-ref 2>/dev/null || true)
if [[ -z "$REF" ]] || ! grep -qE "^SUPABASE_URL=.*//$REF\.supabase\.co" supabase/.env.hosted 2>/dev/null; then
  echo "SUPABASE_URL in supabase/.env.hosted does not match the linked project (${REF:-none})." >&2
  echo "Set the linked project's URL, secret key and passwords there (see README)." >&2
  exit 1
fi

FORCE=false
AI=true
for arg in "$@"; do
  case "$arg" in
    --force) FORCE=true ;;
    --no-ai) AI=false ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "Checking remote migration history..."
# The CLI prints a table or JSON depending on version and caller, so JSON is requested.
# An unreadable answer stops the script rather than counting as an empty project.
if ! REMOTE_APPLIED=$(supabase migration list --linked --output-format json 2>/dev/null |
  python3 -I -c 'import json, sys
text = sys.stdin.read()
data = json.loads(text[text.index("{"):])
print(sum(1 for m in data["migrations"] if m["remote"]))'); then
  echo "Could not read the remote migration history. Check: supabase migration list --linked" >&2
  exit 1
fi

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
  if [[ "$AI" == true && -f supabase/functions/.env ]]; then
    supabase secrets set --env-file supabase/functions/.env
  else
    echo "No API key uploaded: AI help stays disabled."
  fi
else
  echo "No Edge Functions to deploy."
fi

echo "Seeding staff accounts (reads supabase/.env.hosted)..."
./supabase/seed-users.sh .env.hosted

echo "Done. Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY in env.hosted.env to the project's values."
echo "Also turn off sign-up for the project (see README)."
