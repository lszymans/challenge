#!/usr/bin/env bash
# Creates or updates the Customer Success accounts through the Supabase Auth admin API.
# Safe to re-run. Usage: seed-users.sh [env file in supabase/]. The default, .env.local, is for local Supabase;
# .env.hosted is for the hosted project. See .env.local.example. Neither file is committed:
# the secret key and passwords must never go into env.env, which ships in the web build.
set -euo pipefail

cd "$(dirname "$0")"

export ENV_FILE="${1:-.env.local}"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "supabase/$ENV_FILE is missing. Copy .env.local.example and fill it in." >&2
  exit 1
fi

python3 -I - <<'PY'
import json, os, sys, urllib.error, urllib.request

env = {}
for line in open(os.environ['ENV_FILE']):
    line = line.strip()
    if line and not line.startswith('#') and '=' in line:
        key, value = line.split('=', 1)
        env[key.strip()] = value.strip().strip('\'"')

# Active staff per people/employees.csv. The name must match customers.account_manager.
STAFF = [
    ('Nadia Sinclair', 'account_manager', 'SINCLAIR'),
    ('Nadia Upton', 'account_manager', 'UPTON'),
    ('Maria Yardley', 'account_manager', 'YARDLEY'),
    ('Hannah Drummond', 'account_manager', 'DRUMMOND'),
    ('Daniel Banerjee', 'head_of_cs', 'BANERJEE'),
]

required = ['SUPABASE_URL', 'SUPABASE_SECRET_KEY'] + [f'PASSWORD_{s[2]}' for s in STAFF]
missing = [k for k in required if not env.get(k)]
if missing:
    sys.exit(f'Missing in supabase/{os.environ["ENV_FILE"]}: {", ".join(missing)}')

base = env['SUPABASE_URL'].rstrip('/') + '/auth/v1/admin/users'
key = env['SUPABASE_SECRET_KEY']


def call(method, url, body=None):
    request = urllib.request.Request(
        url,
        method=method,
        data=None if body is None else json.dumps(body).encode(),
        headers={'apikey': key, 'Authorization': f'Bearer {key}', 'Content-Type': 'application/json'},
    )
    try:
        with urllib.request.urlopen(request) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        sys.exit(f'{method} failed ({error.code}): {error.read().decode()}')


existing = {u['email']: u['id'] for u in call('GET', f'{base}?per_page=1000')['users']}

for name, role, suffix in STAFF:
    email = name.lower().replace(' ', '.') + '@ledgerline.example'
    body = {
        'email': email,
        'password': env[f'PASSWORD_{suffix}'],
        'email_confirm': True,
        'app_metadata': {'role': role, 'full_name': name},
    }
    if email in existing:
        call('PUT', f'{base}/{existing[email]}', body)
        print(f'updated {email}')
    else:
        call('POST', base, body)
        print(f'created {email}')
PY
