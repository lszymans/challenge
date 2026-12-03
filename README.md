# CS-4 Business Review Pack (Ledgerline)

A Flutter web app that drafts a business review for one customer from the weekly CSV
exports, lets the Account Manager (AM) check and edit it, and saves the approved,
customer-facing version as a PDF. Background and requirements: [docs/CS-4_context.md](docs/CS-4_context.md).

How it works:

1. **Monday refresh** (Data import tab): one person uploads the 9 CSV exports. Files are
   recognised by their columns. The export is saved to Supabase (Storage bucket `exports`, table
   `data_exports`) and shared by every AM.
2. **Reviews tab**: after signing in, the AM sees their own customers, Enterprise first. **All
   accounts** shows everyone's, to cover for a colleague.
3. **Review page**: a rule-based draft is created (AI help is optional, below) and saved in `business_reviews`. A
   "watch out for" line sits at the top. Two views:
   - **Internal brief**: everything, including billing, tickets, churn signals and data
     conflicts. Flagged items must be ticked "I checked the evidence".
   - **Customer deck**: only content that may be shown to the customer. Internal items are not
     offered there, so they cannot be switched in.
   The brief ends with a **Data sources** section: the dates each export file covers, flagging
   files that are missing or hold records dated after the export date.
4. **Approve**: produces the internal brief (PDF) and an editable customer deck (.pptx, upload
   to Drive to open in Google Slides). Both are stored in `review-reports` and downloaded. The
   time from opening to approval is recorded.

Goals and actions from the last review are not in any export, so the brief says "None
recorded"; the AM adds them to the slides if needed. The NPS export has scores only, no
comments.

The deck is built by the `build-deck` Edge Function (`supabase/functions/`, uses
`pptxgenjs`). It accepts customer content only, requires a signed-in staff user and calls no
outside service. `supabase start` serves it locally (restart after adding a function);
`rebuild-dev.sh` deploys it. The Edge runtime downloads the npm packages on first use.

### AI help (Claude), optional

On a draft, **Ask Claude for a draft** suggests ticket themes, an internal "watch out for" line
and an agenda. Anthropic has **no data processing agreement** with Ledgerline, so only this
leaves the company, and the AM sees it before sending:

- Sent: customer ID, plan, dates (data date, renewal, ticket signals, NPS), seats, monthly active
  users, logins and invoice counts, feature flags, ticket counts by month, category and
  priority, matched signal and feature-request names, first-response figures, CSAT ratings, NPS
  scores, and counts and age in days of past-due invoices.
- Never sent: names (customer, contacts, AM), email addresses, ticket subjects or text, invoice
  or contract amounts, payment records, AM notes.

The `review-assist` Edge Function enforces this: any extra field or free text rejects the
request. The customer ID is a pseudonym, not anonymisation, and the signal names are derived
from ticket text by keyword rules.

**Quality limit:** Claude never reads a ticket, so its themes can only restate categories and
counts. The rule-based "watch out for" line stays; Claude's line is shown beside it. AI themes
are internal and must be ticked; AI agenda items are off in the deck until switched on.

Model: `claude-haiku-5-5`, on trial for usefulness (set in the function's `model` constant). It has
no automatic fallback, so a refused request just reports an error. Tokens and cost of every call are
stored in `business_reviews.ai_calls` and, permanently, in the append-only `ai_usage` table.

**Stats tab:** observed review time (open to approval, so breaks are included), AI calls and
cost, and from those: weekly hours at today's 60 reviews a quarter, reviews that fit in 3 hours
a week, and a monthly cost at 40 packs.

Setup: copy `supabase/functions/.env.example` to `supabase/functions/.env` (gitignored), set
`ANTHROPIC_API_KEY`, then `supabase stop && supabase start`. `rebuild-dev.sh` sets it as a
secret on a remote project. Without a key the app works and AI help reports it is not
configured.

## Setup on a fresh clone

Requirements: [FVM](https://fvm.app) (Flutter 3.50.1 is pinned in `.fvmrc`), the
[Supabase CLI](https://supabase.com/docs/guides/cli) and Docker (for local Supabase).

```bash
fvm install
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs
```

### Environment (`env.env`, not committed)

Create `env.env` in the project root:

```dotenv
# Local Supabase: `supabase status` prints both values.
SUPABASE_URL=http://127.0.0.1:54321
SUPABASE_PUBLISHABLE_KEY=sb_publishable_xxxxxxxxxxxxxxxxxxxxxxxx
# Optional, stage only: treat this date (yyyy-MM-dd) as today, so the staleness rules can be
# shown against the data room's as-of date (2026-10-31). Leave it out in production.
SIMULATED_TODAY=2026-11-02
```

Use only the publishable (anon) key in the app. Never put the secret or service-role key in
`env.env`, because the file is bundled into the web build.

### Supabase

Local development:

```bash
supabase start      # applies supabase/migrations and supabase/seed.sql
supabase db reset   # rebuild the local database from the committed files
```

New, empty remote development project:

```bash
supabase login
supabase link --project-ref <ref>
cp supabase/.env.local.example supabase/.env.hosted   # this project's URL, secret key, new passwords
./supabase/rebuild-dev.sh --no-ai   # migrations, seed, Edge Functions, accounts; omit --no-ai to upload the AI key
```

`rebuild-dev.sh` never resets a database. If the linked project already has migrations, it
stops unless you pass `--force`, in which case it pushes only pending migrations.

### Login and accounts

Only signed-in Customer Success staff can read or write data (row level security, role in
`app_metadata`). Every staff member can use every feature. There is no sign-up, password reset
or password change in the app.

Accounts are created by a script that is safe to re-run (re-running also resets passwords):

```bash
cp supabase/.env.local.example supabase/.env.local   # gitignored; fill in key and passwords
./supabase/seed-users.sh                             # run again after `supabase db reset`
```

`supabase/.env.local` holds the **secret** key. Do not move it or the passwords into `env.env`:
that file is bundled into the web build.

Development accounts (fictional; the passwords follow a guessable pattern, so use them only
locally):

| Name | Email | Password |
|---|---|---|
| Nadia Sinclair | nadia.sinclair@ledgerline.example | `Sinclair2026!` |
| Nadia Upton | nadia.upton@ledgerline.example | `Upton2026!` |
| Maria Yardley | maria.yardley@ledgerline.example | `Yardley2026!` |
| Hannah Drummond | hannah.drummond@ledgerline.example | `Drummond2026!` |
| Daniel Banerjee (Head of CS) | daniel.banerjee@ledgerline.example | `Banerjee2026!` |

Local sign-up is disabled in `supabase/config.toml`. On a remote project, also turn off
"Allow new users to sign up" (Authentication settings) and set the minimum password length;
`rebuild-dev.sh` does not push these.

### Run

```bash
fvm flutter run -d chrome -t lib/main_stage.dart   # stage
fvm flutter run -d chrome -t lib/main_prod.dart    # prod
```

To try it with the data room, open **Data import** and upload these files from
`input/ledgerline-data-room/`:
`customers/customers.csv`, `customers/contacts.csv`, `customers/contracts.csv`,
`product/usage_monthly.csv`, `support/tickets.csv`, `support/nps_responses.csv`,
`finance/invoices.csv`, `finance/payments.csv`, `finance/ar_aging.csv`.

Suggested accounts: Highmoor Creative (C1159, Hannah Drummond) is a straightforward account.
Jessop & Orwell Agency (C1273, Nadia Sinclair) has an "overdue" invoice with a matching payment
that hasn't been applied in the ledger. Ellery Legal (C1348, Maria Yardley) has records that
disagree.

## Publishing (Supabase free plan + Firebase Hosting)

1. Set up the Supabase project as above. Use new, strong passwords: the development ones below
   are public in this file.
2. In the Supabase dashboard (Authentication), turn off "Allow new users to sign up" and set the
   minimum password length to 10.
3. `cp env.hosted.env.example env.hosted.env` and fill in the project URL and publishable key.
4. `firebase login`, then `./deploy-web.sh <firebase-project-id>`.
5. Sign in on the published site, import the data room, approve one review (this checks the
   `build-deck` function).

Free plan limits to expect: a project is paused after about a week without activity (restore it
in the dashboard), there are no automatic backups, and database and file storage are capped.

## Tests

```bash
fvm dart analyze lib test
fvm flutter test
```

`test/module/review/service/review_generator_data_room_test.dart` runs the generator over all
396 active customers in `input/`.

`test/integration/supabase_flow_test.dart` runs import → draft → approve → download against a
running local Supabase. It is skipped unless you set its variables:

```bash
SUPABASE_IT_URL=http://127.0.0.1:54321 SUPABASE_IT_KEY=<publishable key> \
  SUPABASE_IT_EMAIL=nadia.sinclair@ledgerline.example SUPABASE_IT_PASSWORD='Sinclair2026!' \
  fvm flutter test test/integration/supabase_flow_test.dart
```

The integration test writes a real export and reviews into the database it targets.

## Assumptions and uncertain definitions

The UI shows these under "How these numbers were built" for each section.

- `active_users` is not defined in the data room. Utilisation = active users ÷ licensed seats,
  as exported.
- `invoices_sent` / `payments_collected_usd` are assumed to be the customer's own billing run
  through Ledgerline ("value delivered"). Time to payment for the customer's own clients is
  not in any export. Only Ledgerline's invoices to the customer are.
- Ticket `pending` is read as "waiting on the customer". Open and pending both count as
  unresolved.
- The Enterprise first-response SLA uses business hours (Mon–Fri 8:00–18:00 US Central, the
  ticket timezone). There is no holiday calendar, so the result is approximate.
- For `written_off` invoices, `paid_date` is read as the write-off date: in the data room it
  is always issue date + 150 days, matching the automatic card write-off rule. This is
  inferred, not documented.
- Invoice status is shown as recorded in the ledger. Cash application lags 3–5 working days,
  so overdue items always read "Overdue per records as of [date]; confirm with Finance before
  raising". Unapplied receipts are matched to a customer by invoice number in the memo, or by
  full normalised payer name and amount, and shown as "possible match", never as settled.
- Sensitive ticket signals (cancellation, legal, data exposure, chargeback, ownership change)
  and expansion signals are keyword rules on the ticket text. They are prompts for the AM to
  check, and tickets can be mis-tagged or contradict the CRM.
- Pack text and the PDF are in English (customer-facing content). The UI is translated (en, pl).

## Project tooling

### Build Runner

```bash
fvm dart run build_runner build --delete-conflicting-outputs
```

### Translations

```bash
fvm flutter pub run easy_localization:generate -S assets/translations -O lib/common/resource/l10n
fvm flutter pub run easy_localization:generate -S assets/translations -O lib/common/resource/l10n -o locale_keys.g.dart -f keys
```
