# sql-banner-toolkit

My cross-project preferences — how I want work done, committed, tested and
explained — live in **`300pages/claude-config`**. Read its `CLAUDE.md` before
starting and follow it alongside everything below.

If that repo is not attached to this session you cannot fetch it, and retrying
will not help; say so rather than guessing at the conventions.

## What this is

Oracle SQL queries against a Banner/Ellucian instance, written to be run by hand
in SQL Developer and published so other Banner schools can adapt them. One
folder per subject area, and inside it one folder per query holding the `.sql`
and its own README; the subject-area README is an index. The subject areas vary —
do not assume the repo as a whole shares the purpose of whichever folder you
happened to open.

**This repo is public.** Real student data, rosters and pasted response lists
never land in it — placeholders only, and a pass looking solely for identifying
detail before anything is committed.

## The plan lives outside the repo

The publishing order, query inventory and upgrade backlog are in a Google Doc in
Stephanie's Drive titled **`sql-banner-toolkit: upgrade plan`**. It is shared with
another assistant she uses at work, so it is written to stand on its own. Search
Drive for that title before planning work here, and after each commit update its
status, backlog, change log and the date at the top. If the Drive or Docs
connector is not available in the session, say so rather than working from
memory. The link stays out of this file because the repo is public.

## Things that will bite you here

- **Do not write `CASE WHEN`.** It has produced real bugs here more than once,
  and avoiding it is a settled decision rather than a style preference. Use
  `DECODE`, a presence-based CTE, or two filtered CTEs split on the condition —
  the existing query does the last of those and says so inline. If a rewrite
  trades one complexity for another or costs performance, name the tradeoff; do
  not comply silently.
- **`DECODE` substitutes only where it is genuinely equivalent** — one column,
  one condition, a flat mapping. Do not stretch it across multiple conditions to
  avoid `CASE`. That makes things worse, and saying so is the right answer.
- **`AR_STATUS` is a trap for readers.** The labels mirror what Banner screens
  display, so `C` prints as "Confirmed" and `Y` prints as "Accepted" — but
  Confirmed is the *temporary* hold and Accepted is the permanent one. The
  inline comment glosses what they actually mean. Both are correct; do not
  "fix" either one to match the other.
- **Email is the only join key back to Banner**, because it is the only field
  the RCC form validates. A known weak point, documented as such — not an
  oversight waiting to be solved.
- **Banner term codes are `YYYYTT`,** and the arithmetic on them is deliberate:
  `CURRENT_TERM - 200` steps back exactly two academic years within the same
  term period. It is not date subtraction.
- **`DEFINE CURRENT_TERM` is silent** — it does not prompt for a value. A
  comment claiming that it prompts has already been wrong here once.
- **Flag a file that holds more than one statement** to Stephanie before
  working on it (her request, 2026-12-11). A term set in a `WITH` CTE covers
  only the statement it opens, and Ctrl+Enter runs only the statement under
  the cursor, so a second statement can silently run on a different term or
  not run at all. Whether it stays one file is her call.
- **Audit notes are dated and environment-specific.** "Duplicate addresses:
  effectively zero" was true of this instance in 2026-08, and is why the
  fallback logic was removed. Do not generalise those findings to another Banner
  instance, and re-date them whenever they are re-checked.

## Before committing

Read the query and its README together — the output column table, the column
names and their order all have to still match. Two mismatches have been caught
that way already.

Then the public-repo pass: `RCC_RESPONDENTS` and anything like it holds
placeholders, with no real addresses, no Banner IDs and no named individuals.

A new query gets its own folder inside its subject area, a README in the shape
of the existing ones, and a line in that subject area's index README. A new
subject area also gets a row in the root `README.md` table. Anything true only
of one query goes in its README, never here — this file has to stay correct
whatever folders exist.

Naming: lowercase words joined with hyphens, the same name for the query's
folder and its `.sql`. The first word says what the query checks, so related
queries sort together; `audit-` is kept for reports used in VA audits. No
windows or thresholds that might change (the README gives the current value),
and no dates or versions. The README and the commit message record the
original filename.
