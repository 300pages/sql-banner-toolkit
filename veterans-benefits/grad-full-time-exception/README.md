# Graduate Full-Time Exception (Banner / Oracle SQL)

Lists VA benefit users who have the graduate full-time exception cohort
(`GRTMD`) from a given term on. Graduate School policy counts these students as
full time regardless of their hours, usually because they are on dissertation
or thesis credit, so they can be certified as full time.

**File:** `grad-full-time-exception.sql` (originally
`REPORTbenefituserfulltimegradexception.sql`)

## What it does

1. Takes students with a `GRTMD` cohort in `SGRCHRT` effective on or after the
   start term.
2. Keeps those with any VA certification on record (`SGRVETN`, any term).
3. Returns one row per student and cohort effective term.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SGRCHRT`, `SGBSTDN`, `SPRIDEN` and `SGRVETN`
- `GRTMD` is this instance's cohort code; another school will have its own.

## Before you run it

1. **Set the start term.** It is hardcoded as `'202508'` on the
   `SGRCHRT_TERM_CODE_EFF` line (marked `--query defined term`).

## Output columns

| Column | Meaning |
|---|---|
| `STUDENT_ID` | Banner ID |
| `LAST_NAME` | Legal last name |
| `FIRST_NAME` | Legal first name |
| `TERM_GRAD_FULL_EXCEPTION` | Effective term of the `GRTMD` cohort row |

Sorted by Banner ID.

## Assumptions specific to this environment

- **"Benefit user" means any VA certification ever,** not one for a recent
  term.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- The start term is hardcoded rather than set with `DEFINE`.
- `SGBSTDN` is joined but never used. The join multiplies rows, which
  `DISTINCT` then hides.
- A student with the cohort in several terms appears once per term.
