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
   latest admitted entry term (`SARAPPD` decision `AI`) is after the current
   term.
4. Returns their UNCG email (`TEMA`), name, current hours and admit term.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `GWBMILT`, `SPRIDEN`, `SFRSTCR`, `STVRSTS`, `SGRVETN`,
  `GOREMAL`, `SFBETRM`, `SARADAP` and `SARAPPD`
- `GWBMILT` is a local table (the `GW` prefix) fed from the admissions
  application, so another Banner school will need its own source for the
  benefits indicator.

## Before you run it

1. **Set the term.** Edit the `DEFINE CURRENT_TERM` line at the top (Banner
   `YYYYTT` format, e.g. `202601`).
2. **Run the whole script with F5 (Run Script), not Ctrl+Enter.** `DEFINE`
   only takes effect when the script is run as a script.

## Output columns

| Column | Meaning |
|---|---|
| `SPRIDEN_ID` | Banner ID |
| `GOREMAL_EMAIL_ADDRESS` | UNCG email (`TEMA`), any status |
| `SPRIDEN_LAST_NAME` | Legal last name |
| `SPRIDEN_FIRST_NAME` | Legal first name |
| `CREDIT_HR_SUM` | Current-term enrolled credit hours; empty if not registered |
| `ADMIT_TERM` | Latest entry term with an admit decision (`AI`); empty if none |

Sorted with the latest admit term first, then by name.

## Assumptions specific to this environment

- **Term code arithmetic.** Term codes are `YYYYTT`, so `ADMIT_TERM >
  CURRENT_TERM` means a later term.
- **`AI` is the admit decision code** in this instance's `SARAPPD`.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- `SFBETRM` and `SGRVETN` are joined but never used. The `SFBETRM` join
  multiplies rows (one per term on record), which `DISTINCT` then hides.
- The email is a raw `GOREMAL` `TEMA` join with no status filter, so a student
  with more than one `TEMA` row (for example an old inactive one) appears once
  per address. [`rcc-missing`](../rcc-missing/)'s `STUDENT_EMAIL` picks one
  active address.
- `SARAPPD` is joined on PIDM and entry term but not application number, so a
  decision on one application can stand in for another.
- `ADMIT_TERM > CURRENT_TERM` is strict: a student admitted for the current
  term who has not registered yet is not listed.
- `&&CURRENT_TERM` is compared unquoted with text term columns. SQL Developer
  substitutes the bare number and Oracle converts implicitly, so it runs, but
  the comparison is numeric rather than text.
