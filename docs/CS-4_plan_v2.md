# Business review output v2: internal brief and editable customer deck

**Status:** stages 1-5 implemented, and the deck was checked in Google Slides. Added since this plan: sign-in for Customer Success staff, optional AI help (Claude Haiku 5.5, anonymised data only), a Stats tab (review time and AI cost) and review status filters. Only stage 6 (validation runs) is still to do.

## Context
Maya reviewed the Duarte Strategy sample (`input/conversation2.txt`). The content is broadly right, but:
- One mixed document lets sensitive items reach the customer. Today the AM can switch **any** item, billing included, into the customer PDF.
- AMs won't use a locked PDF. They need an editable deck.
- Missing: what the customer wanted at the last review and whether we delivered it, and a "watch out for" line.

The outcome is two files per approved review: an **internal brief (PDF)** and a **customer deck (editable .pptx, opened in Google Slides)**. Each is generated fresh, so last quarter's deck is no longer needed as a starting point.

## What goes where

| Content | Internal brief | Customer deck |
|---|---|---|
| "Watch out for" line (top of page 1) | ✔ | never |
| Account overview (plan, seats, renewal, connected systems) | ✔ | ✔ |
| Contract history and value, attendees, departed contacts | ✔ | never |
| Value delivered, adoption and charts, unused plan features | ✔ | ✔ |
| Support summary (volume, response time) | ✔ | ✔ |
| Ticket text, open and sensitive tickets, SLA misses, CSAT detail | ✔ | never |
| Billing | ✔ | never |
| Churn signals, NPS history, expansion ideas and prices | ✔ | never |
| Data conflicts and caveats | ✔ | never (only the "data as of" date) |
| Last review goals and actions | ✔ | only if the AM switches an item on |
| Proposed agenda | ✔ | ✔ |

The split is **strict**: an item marked "never" has no toggle to move it into the deck. If an AM really wants to raise one, they type it into the slides themselves.

## Stages (the app stays runnable after each)

### 1. Audience split and section selection
- `ReviewItem` (`lib/data/review/entity/review_pack.dart`): replace `customerFacingByDefault` with `audience` (`internalOnly`, `customerOptional`, `customerDefault`). Set it per item in `ReviewGenerator` according to the table.
- Review page: two tabs, **Internal brief** and **Customer deck**. Internal items show no "include in deck" switch.
- Every section can be switched off per output, stored next to the item decisions.
- Add a pack version. Older drafts show "Redraft to use the new layout"; approved reviews keep their original PDF.
- Test: for all 396 active customers, no `internalOnly` item can appear in deck content, whatever the decisions.

### 2. "Watch out for" line
- Deterministic, at most three reasons, in this order:
  1. Cancellation, legal or data-exposure ticket.
  2. Ownership change.
  3. Overdue "per records, confirm with Finance".
  4. Latest NPS of 6 or lower.
  5. Utilisation drop.
  6. Renewal within 90 days.
- With no signals it reads "Nothing flagged in the data", never "healthy".
- Shown at the top of the review page and of the brief.

### 3. Last review: goals and actions (changed at implementation)
- Goals live in different places (HubSpot notes, Gong, the AM's head), so **no notes import is built**.
- The brief says **"None recorded"** and the AM adds goals and actions in Google Slides if needed.

### 4. Editable customer deck (.pptx)
- Supabase Edge Function `supabase/functions/build-deck` using `pptxgenjs` (a new dependency). It gives editable text boxes and **native charts**, so an AM can reword or delete a chart.
  - It accepts only a `CustomerDeck` payload, which has no fields for internal data.
  - It requires a signed-in staff user.
  - It calls no outside service.
- Slides: title, account overview, value delivered (with chart), adoption (with chart), support summary, agreed actions (only if the AM included them), agenda.
- Start with a half-day spike: confirm the library runs in the Edge runtime and that the file opens cleanly in Google Slides with charts editable. If either fails, fall back to running the same library in the browser.
- `rebuild-dev.sh` already deploys functions; add the local serve step to the README.

### 5. Internal brief and approval
- `ReviewPdfBuilder` renders the internal brief: watch-out line, then billing with evidence, tickets, churn signals, NPS, expansion, data issues, last review, AM notes. It is marked "Internal, do not forward".
- Approve produces both files. A new migration adds `brief_path` and `deck_path` to `business_reviews`; the history offers both downloads.
- The current rule stays: every flagged item is ticked before approval.

### 6. Validation Maya asked for
- She asked how the **overdue** (Jessop & Orwell) and **conflicting records** (Ellery Legal) accounts came out, and how long **someone new** took. Your 15 minutes covers only the easy account, so these still need running. Use the current version now rather than waiting for stages 1–5.
- For each run, record the minutes, who ran it, what the pack got wrong, and what the AM had to add.
- The app's recorded time runs from opening to approval, including breaks and resumed drafts, so time each test by hand as well.
- After stage 4, repeat all three and include opening the deck in Google Slides.

## Limits to tell Maya
- **"Unhappy NPS comments":** no NPS comments will be delivered; the export has scores only. The brief shows score, respondent and date.
- **Last review goals:** not imported; the AM adds them in the slides.
- **Google Slides:** the AM uploads the .pptx to Drive; there's no direct Google integration.

## Questions for the Head of CS
- Is there an existing deck template or brand style to copy? Without one I'll use a plain layout.
- Should CSAT appear in the customer deck? The plan keeps it internal.

## Verification (each stage)
- `fvm dart analyze lib test`, `fvm flutter test`, translations `check`, web build.
- Generator and deck-payload tests on the validation accounts, plus the full data-room run.
- Edge Function: an anonymous call is rejected; a generated deck is opened in Google Slides.
- Browser check of both tabs, approval and both downloads.
