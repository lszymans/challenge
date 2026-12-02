# CS-4 Business review preparation: development context

A summary of the data room (`input/ledgerline-data-room/`) and the COO interview (`input/conversation_with_COO.txt`), so the CSVs don't need to be reloaded during development.
Ledgerline is fictional. **As-of date: 2026-10-31.** Currency: USD. Times in tickets/leads: US Central.

## 1. The company in brief

- B2B billing and subscription SaaS for professional services firms (consultancies, law, architecture, agencies, engineering, accounting, IT services). Firms use it to invoice their clients, run retainers and milestone billing, collect payments and give clients a portal. It integrates with QuickBooks Online and Xero.
- ARR $8.53M, 396 active customers (508 including churned), 46 staff, roughly break-even. NRR 97%, GRR 93.1%.
- Plans (per seat, annual contracts; billed annually, quarterly or monthly):

| Plan | $/seat/mo (2025+) | Pre-2025 | Platform fee | Min seats | Adds |
|---|---|---|---|---|---|
| Core | 47 | 45 | – | 8 | invoicing, payments, portal, 1 accounting integration |
| Growth | 68 | 65 | – | 12 | + retainers, milestones, approval rules, scheduled reports |
| Enterprise | 88 | 85 | $12,000 | 20 | + multi-entity, SSO, API, named AM, 1h first-response SLA |

  `arr = seats × price × 12 + platform_fee` holds for every contract row. Seats can be added at renewal (expansion); reductions only at renewal.
- Customer Success: Head of CS **Daniel Banerjee**. Four Account Managers: **Nadia Sinclair, Nadia Upton, Maria Yardley, Hannah Drummond**. COO (the person interviewed): **Maya Lindqvist**.
- Tool stack: HubSpot (CRM, deals, contacts), Zendesk (tickets), Stripe + QuickBooks (billing/AR), Ledgerline admin panel (usage; **no API**, so engineering exports `usage_monthly.csv` by hand), Google Slides. No data warehouse or BI tool; reporting is done in Google Sheets from exports. Finance can't see Zendesk; Support can't see QuickBooks.

## 2. The CS-4 process today

- **Owner:** Account Managers. **Frequency:** quarterly for larger accounts. **Volume:** about 60 enterprise accounts, plus requests.
- **Time:** about **10 h/week** across the team; **2–3 h per review**, so only the largest accounts get one.
- **Steps:** (1) pull usage and adoption numbers, (2) summarise support history, (3) build the slide deck, (4) propose next steps and any expansion.
- **What actually happens** (from the COO; the Head of CS should confirm): about 2 weeks before the meeting the AM pulls contract value, renewal date and contacts from HubSpot, exports usage into a spreadsheet to chart it, scans Zendesk for recent tickets and *sometimes* asks Finance about unpaid invoices (often skipped, so unpaid invoices come up on the call). They copy last quarter's deck, write wins/concerns, draft an agenda, and send it to the main contact 1–2 days ahead.
- **Where the time goes:** finding and stitching data (≥1 h) > building the story and agenda > interpretation (quickest; AMs know their accounts).
- Related processes the pack can serve: **CS-2** Renewal prep (12 h/wk), **CS-3** Account health/churn risk ("most churned customers were marked green the quarter before"), **CS-5** Spotting expansion ("found by accident": seat-limit or higher-plan-feature asks aren't flagged).

## 3. Goals and requirements (from the COO interview)

**Targets**
- CS-4 time goes from **10 h/week to under 3 h/week** (≥70% cut) **within a quarter**, with quality holding.
- **The number of accounts reviewed should rise a lot** without anyone working more. This is the KPI the COO watches.
- Per review: from 2–3 h to **about a 20-minute AM check**, and the pack must be good enough that the AM would send it.

**Scope: draft the whole review pack**, not only a support summary:
- account snapshot (plan, seats, ARR, renewal date, AM, contacts/roles, contract history)
- value delivered: invoices sent through Ledgerline, payments collected, time to payment
- usage and adoption trends: active users vs seats, logins, feature adoption
- support history: themes, open issues, sensitive tickets
- billing status (with caveats, see below)
- NPS trend
- wins and concerns, proposed agenda, next steps, expansion opportunities
- the AM checks the evidence, adds context and decides what is shared with the customer (human in the loop).

**Data refresh**
- Prototype runs on exports, **not** live HubSpot/Zendesk/Stripe APIs. An AM pulling 5 exports per review would defeat the purpose.
- **Weekly Monday refresh** of all exports, done by one person. It likely falls to the Head of CS or AM assigned by him (duty can be rotated every week based on employees availability and vacations). It must be **runnable in about 10 minutes without help**; check this with the Head of CS.
- The AM only **picks a customer** and generates the pack.
- Every pack shows the **data as-of date / date range** of each source.
- **If the Monday export didn't land**, warn **the AM generating the pack** (not only a manager) and let them choose to continue with the last data.
- **If data is more than a week old**, clearly mark the **billing and open-ticket sections as STALE**; don't reuse them silently.

**Billing caveat (critical)**
- Cash application lags **3–5 working days** (bank transfers and cheques are matched by hand), so an invoice can show unpaid although the money arrived.
- Overdue invoices must be worded as **"Overdue per records as of [date]; confirm with Finance before raising"**, with the invoice and payment evidence shown behind the warning.
- Never present an overdue balance as confirmed, and never put it in customer-facing text without the AM's explicit approval.
- Collections policy: don't chase disputed invoices or customers with an open support escalation without the AM; nothing goes to one of the 50 largest accounts without a person reading it first.

**Validation the COO expects** (deliverables to show)
1. Run on **three real data-room accounts**: one straightforward, one with an overdue invoice, one where the records are incomplete or disagree (where "our last two tools fell over").
2. **Time the AM review** (open pack → approve) with **someone who doesn't know the tool**, and report observed times, not the target.
3. **Log AI usage per pack**, with cost from the model's actual pricing.
4. Convert this into the **weekly picture** (hours vs the 10 h → <3 h target, extra accounts per quarter) and a **monthly cost estimate** at that volume.
5. List **what the pack still gets wrong** that the AM must catch, and what it would take to put it in front of the AMs on Monday.

**Compliance constraint (SLA policy):** tickets often contain card fragments, bank details and customers' client lists. *"Ticket content must not be sent to a new vendor without a data processing agreement approved by legal."* Sending ticket text to an LLM API needs a legal-approved DPA, or redaction of PII and payment data before the call. Flag this to the COO.

## 4. Input files needed for CS-4

All paths are relative to `input/ledgerline-data-room/`. Join key: `customer_id` (C1001…C1508).

| File | Rows | Use in the pack | Key columns |
|---|---|---|---|
| `customers/customers.csv` | 508 | account snapshot, AM, renewal, customer picker | customer_id, name, industry, country, employees, plan, status, signup_date, churn_date, billing_frequency, payment_method, current_seats, current_arr, renewal_date, account_manager, accounting_integration |
| `customers/contacts.csv` | 967 | attendees, sponsor, who to send to | contact_id, customer_id, first_name, last_name, email, role (Billing contact / Account admin / Account admin and billing / Executive sponsor), status (`active` / `left the firm; still on invoice emails`) |
| `customers/contracts.csv` | 1,757 | ARR and seat history, expansion/contraction | customer_id, term_start, term_end, plan, seats, price_per_seat_per_month, platform_fee, arr, change_type (new / renewal / expansion / contraction / in force at 1 Jan 2023), prior_arr |
| `product/usage_monthly.csv` | 6,955 | adoption trends, value delivered (2025-05 → 2026-10, 18 months) | month, customer_id, seats_licensed, active_users, logins, invoices_sent, payments_collected_usd, uses_retainers, uses_milestones, uses_client_portal (yes/no), accounting_integration |
| `support/tickets.csv` | 1,041 | support history, themes, open issues, risk/expansion signals (2026-07-01 → 2026-10-31, full text) | ticket_id, created_at, customer_id, requester_name/email, channel, subject, body, category (How-to / Billing / Bug / Account change / **blank**), priority, assignee, first_response_at, status (solved / pending / open), resolved_at, csat_rating (1–5, mostly blank) |
| `support/nps_responses.csv` | 820 | sentiment trend (quarterly surveys 2025-03 → 2026-09) | response_id, survey, responded_on, customer_id, respondent_email, score |
| `finance/invoices.csv` | 6,062 | billing status, time to payment | invoice_id, customer_id, type (subscription / implementation), issue_date, due_date, amount, status (paid / open / overdue / payment_failed / written_off), paid_date, payment_method |
| `finance/payments.csv` | 5,808 | evidence behind overdue warnings; **unapplied receipts have an empty invoice_id** | payment_id, received_date, amount, method, payer_name, memo, applied_date, invoice_id |
| `finance/ar_aging.csv` | 117 | open/overdue snapshot (matches invoices exactly) | invoice_id, customer_id, amount, days_past_due, bucket, status |
| `docs/pricing_and_packaging.md` | – | expansion maths (seats × price, plan upgrade) | – |

Useful but optional: `sales/opportunities.csv` (open renewal opps for enterprise accounts, e.g. "Renewal: not started" / "terms sent"); `docs/sla_policy.md` (Enterprise 1-business-hour first response, Mon–Fri 8–18 Central); `docs/billing_engine_rewrite_2026.md` (16 Mar 2026 billing changes that explain many billing tickets); `docs/collections_policy.md`; `docs/templates/renewal.md`; `support/help_center_articles.csv`.
Not needed: leads, marketing, P&L, payroll, vendor bills, people, deal notes, proposals.

## 5. Data facts and quirks to design for

**Population**
- 57 active **Enterprise** accounts, the CS-4 core scope (ARR $28.9k–$103.9k). The top 60 by ARR are 56 Enterprise + 4 Growth (threshold about $35k). AM split for Enterprise: Upton 16, Sinclair 15, Yardley 15, Drummond 11. 230 Growth accounts are the natural next tier once prep is cheap.
- Every active customer has 18 months of usage, latest contract = `customers.csv` (no mismatches), usage seats = licensed seats. `active_users` is never above seats.

**Billing disagreements (the "overdue but paid" problem)**
- 7 **unapplied payments** ($87,335) received 2026-10-17 → 10-31 have no invoice_id. Match them by payer_name (inconsistent case, e.g. "BRANDT & LOWELL CPAS"), amount and memo ("INV-25845", "Invoice 25937", "inv25867 Yardley").
- **Jessop & Orwell Agency (C1273, Enterprise):** INV-25784 for $62,688 is "overdue", 36 days past due, but a $62,688 payment from "Jessop & Orwell Agency" arrived 2026-10-17, unapplied. Name matching on "Jessop" alone also hits **Delacroix, Jessop & Co (C1161)**, which has its own overdue invoice, so match on amount + full name.
- Achebe + Pemberton (C1505): $8,000 implementation invoice open, matching $8,000 receipt unapplied. Kingsway (C1469): two $5,100 overdue invoices, one unapplied $5,100 receipt.
- 8 Enterprise accounts have overdue invoices: C1264, C1154, C1273, C1073, C1161, C1316, C1361, C1282.
- All 144 `written_off` invoices (all card) carry a `paid_date` exactly 150 days after issue. This is the automatic card write-off date (collections policy), not a payment. It is inferred, not documented (e.g. Ellery Legal INV-24416).

**Support data**
- **23% of tickets have no category** and tags can be wrong (a cancellation request is tagged "Billing").
- Subjects are useless ("hi", "URGENT", "Re: Fw: Re:"), so classify from the **body**.
- **45% of ticket requesters are not in contacts.csv**. Don't assume the requester is a known contact.
- Some ticket bodies contradict the account record (a 16-seat Enterprise account calls itself "a 6-person consultancy"; a quarterly-billed account says it moved "monthly to annual"). Treat ticket claims as unverified.
- Enterprise accounts: 235 tickets. About half have a first response more than 1 wall-clock hour after creation; the SLA counts **business hours** (Mon–Fri 8–18 Central), so compute it that way.
- CSAT is blank on about 73% of tickets. Ticket history covers only Jul–Oct 2026 (4 months); older history is only in `tickets_monthly.csv` aggregates.

**Other gaps**
- NPS: 9 Enterprise accounts have **no NPS response** (C1060, C1219, C1329, C1337, C1348, C1413, C1440, C1485, C1505). Show "no data", not a score.
- Contacts flagged "left the firm; still on invoice emails" (52). Never address the pack to them.
- **Northgate Technology Services (C1394)** is Enterprise with **16 seats**, below the 20-seat minimum, after a contraction from 23. Flag it as a records anomaly.

**Signals the pack should surface**
- *Expansion* (CS-5): seat utilisation at or near 100% (Bramwell Legal C1067 1.00, Zeller Strategy C1252 0.95, Eastman Media C1419 0.95, Lakeshore C1085 0.92); Growth accounts asking about SSO, API or multi-entity; unused features (retainers, milestones, portal) as adoption plays.
- *Churn risk* (CS-3): falling utilisation (Glover Strategy C1316 0.52 → 0.20 with an overdue invoice and renewal 2026-12-13; Duarte Strategy C1096 0.55 → 0.36; Tavish, Brandt & Co C1329 0.56 → 0.33); low NPS (Devlin Whitlock C1222: 3, utilisation 0.20); cancellation, legal, chargeback or acquisition tickets; departed contacts; renewal inside 90 days.
- Utilisation = `active_users / seats_licensed`. Value delivered = `invoices_sent`, `payments_collected_usd`. Time to payment = `paid_date − issue_date` on the customer's invoices.

## 6. Suggested validation accounts (the three-account test)

| Case | Account | Why |
|---|---|---|
| Straightforward | **Highmoor Creative (C1159)**, Enterprise, $73,248 ARR, 58 seats, AM Drummond, renewal 2027-09-06 | ~83% utilisation, all features on, Xero, invoices paid on time, NPS 9–10 across 5 surveys, 6 benign tickets (one multi-entity "new office in Calgary" ask that the plan already covers, one invite-link bug) |
| Overdue invoice | **Jessop & Orwell Agency (C1273)**, Enterprise, $62,688, AM Sinclair, renewal 2027-08-26 | INV-25784 "overdue" 36 days, yet a matching unapplied payment arrived 2026-10-17 → must show "Overdue per records as of 2026-10-31; confirm with Finance" plus the payment evidence. Also NPS 5, 5 and only ~54% utilisation. (Backup: Glover Strategy C1316, real overdue + usage collapse + renewal in 6 weeks) |
| Records disagree / incomplete | **Ellery Legal (C1348)**, Enterprise, $70,080, AM Yardley | CRM says active, renewed to 2027-06-16, healthy usage, but ticket T880410 (2026-08-16, tagged *Billing*, status *solved*) says "we're done, cancel the account and do not renew us in March" (the renewal is in June). A later ticket reports an acquisition and a change of account owner. No NPS at all. Past card invoice written off. (Backup: Northgate Technology C1394, Enterprise below min seats + contradictory tickets) |

## 7. Sizing the target

- Today: about 60 reviews/quarter ≈ 4.6/week × 2–3 h ≈ 10 h/week. ✔ matches.
- At about 20 min of AM check per pack: 4.6/week ≈ 1.5 h/week. With a 3 h/week budget, about 9 packs/week ≈ **115–120 reviews/quarter**, enough for all 57 Enterprise accounts plus about 60 top Growth accounts (or the at-risk and renewal-due ones from CS-2/CS-3).
- Add the Monday refresh (≤10 min/week) to the weekly total. Report AI cost per pack and per month at that volume (about 40 packs/month).

## 8. Open questions and risks

- Monday refresh: decided. The Head of CS and the AMs share it; the Head of CS decides who runs it each week.
- AI: Legal has not signed a data processing agreement with Anthropic and none is planned for this release, so only anonymised data (categories, counts, dates, usage figures, customer IDs) is sent. No ticket text, names, contact details or amounts leave the app.
- NPS comments will not be delivered: the NPS export has scores only.
- Usage export depends on engineering running it by hand (admin panel has no API).
- What the AM still has to catch: mis-tagged or contradictory tickets, unapplied payments, departed contacts, context that isn't in any system (calls, emails, Gong).
