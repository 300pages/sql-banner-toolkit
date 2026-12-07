# Certified Out-of-State Students (Banner / Oracle SQL)

Lists students VA-certified and registered for a term whose residency is not
in-state, from the student record in effect for that term. It is a check that
no in-state tuition (Choice Act), Yellow Ribbon or similar review has been
missed for an out-of-state student.

**File:** `residency-out-of-state.sql` (originally
`REPORTcertifiedoutofstate.sql`)

## What it does

1. Takes every VA certification for the term (`SGRVETN`).
2. Keeps students with enrolled credit hours > 0 in the term.
3. Finds each student's latest `SGBSTDN` record effective on or before the term
   and keeps those whose residency code is not `I` (in-state).

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SGRVETN`, `SFRSTCR`, `STVRSTS`, `SGBSTDN`, `SPRIDEN` and
  `STVVETC`

## Before you run it

1. **Set the term.** Edit the `DEFINE CURRENT_TERM` line at the top (Banner
   `YYYYTT` format, e.g. `202508`).
2. **Run the whole script with F5 (Run Script), not Ctrl+Enter.** `DEFINE`
   only takes effect when the script is run as a script.

## Output columns

| Column | Meaning |
|---|---|
| `STUDENT_ID` | Banner ID |
| `LAST_NAME` | Legal last name |
| `FIRST_NAME` | Legal first name |
| `CREDIT_HR_SUM` | Enrolled credit hours for the term |
| `SGBSTDN_RESD_CODE` | Residency code on the student record in effect for the term |
| `STVVETC_DESC` | Benefit chapter of the certification |

Sorted by name.

## Assumptions specific to this environment

- **`I` is the in-state residency code** in this instance.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- `<> 'I'` also drops students with no residency code, since a comparison with
  an empty value is never true.
- A block reading residency exceptions from `SWBRESD` (a local table) is
  commented out, in the CTE list, the columns and the joins. It is not run.
- `&&CURRENT_TERM` is compared unquoted with text term columns. SQL Developer
  substitutes the bare number and Oracle converts implicitly, so it runs, but
  the comparison is numeric rather than text.
- A student with more than one certification row for the term appears once per
  benefit chapter.
