# Benefits Intended, Never Certified (Banner / Oracle SQL)

Lists students who have indicated they intend to use VA education benefits but
have never been VA-certified, and who are either registered for the current
term or admitted for a later one. It is an outreach list: these students may
not know they need to request certification.

**File:** `benefits-intended-never-certified.sql` (originally
`OUTREACHindicatedbenefitsnocerts.sql`)

## What it does

1. Starts from students whose VA education benefits indicator is `Y` in
   `GWBMILT`. The indicator comes from the admissions application.
2. Drops anyone with any VA certification on record (`SGRVETN`, any term).
3. Keeps students with enrolled credit hours > 0 in the current term, or whose
   latest admitted entry term (`SARAPPD` decision `AI`, on the same
   application) is after the current term.
4. Picks an outreach email per student: their active UNCG email (`TEMA`),
   falling back to an active UNCG email listed as EMA only if no TEMA exists.
   This is the same rule as [`rcc-missing`](../rcc-missing/)'s `STUDENT_EMAIL`.
5. Keeps a student with no active UNCG email, and flags them.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `GWBMILT`, `SPRIDEN`, `SFRSTCR`, `STVRSTS`, `SGRVETN`,
  `GOREMAL`, `SARADAP` and `SARAPPD`
- `GWBMILT` is a local table (the `GW` prefix) fed from the admissions
  application, so another Banner school will need its own source for the
  benefits indicator.

## Before you run it

1. **Set the term.** Edit the `DEFINE CURRENT_TERM` line at the top (Banner
   `YYYYTT` format, e.g. `202601`). It sets the value silently; it does not
   prompt.
2. **Run the whole script with F5 (Run Script), not Ctrl+Enter.** `DEFINE`
   only takes effect when the script is run as a script.

## Output columns

| Column | Meaning |
|---|---|
| `SPRIDEN_ID` | Banner ID |
| `EMAIL_ADDRESS` | Active UNCG outreach address (TEMA, or EMA if no TEMA), trimmed and lowercased; empty if neither exists |
| `SPRIDEN_LAST_NAME` | Legal last name |
| `SPRIDEN_FIRST_NAME` | Legal first name |
| `CREDIT_HR_SUM` | Current-term enrolled credit hours; empty if not registered |
| `ADMIT_TERM` | Latest entry term with an admit decision (`AI`); empty if none |
| `FLAG` | `NO UNCG EMAIL - MANUAL CHECK` when there is no active @uncg.edu TEMA or EMA to send to; otherwise empty. Same wording as `rcc-missing` |

Sorted with the latest admit term first, then by name. Students with no admit
term sort first.

## Assumptions specific to this environment

- **Term code arithmetic.** Term codes are `YYYYTT`, so `ADMIT_TERM >
  CURRENT_TERM` means a later term. The comparison is made as text, which
  orders `YYYYTT` codes correctly.
- **`AI` is the admit decision code** in this instance's `SARAPPD`.
- **Outreach uses active addresses only** (`GOREMAL_STATUS_IND = 'A'`), since a
  deactivated address is not a valid one to send to.

## Audit notes

Dated, and true of this institution's Banner instance only.

- **Upgrade check, 2026-12.** The upgraded query was compared with the version
  first published. On term `202601` it returned the same rows plus 8 more
  students, none fewer: all 8 have no UNCG email row at all, so the first
  version dropped them, and the upgrade keeps them with the
  `NO UNCG EMAIL - MANUAL CHECK` flag. The email and admit-term changes
  affected no student that term. On the current term the two versions
  returned exactly the same rows.

## Known limitations

- `ADMIT_TERM > CURRENT_TERM` is strict: a student admitted for the current
  term who has not registered yet is not listed.
- Any `AI` decision on an application counts, even if a later decision on the
  same application changed it.
