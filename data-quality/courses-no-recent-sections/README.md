# Courses With No Recent Sections (Banner / Oracle SQL)

Lists catalog courses that are still active but have had no section in the last
five years: candidates for inactivation.

**File:** `courses-no-recent-sections.sql` (originally `inactivecourses.sql`)

## What it does

1. Takes each course's latest catalog row (`SCBCRSE`, highest effective term).
2. Keeps courses whose status is not inactive (`I`), leaving out placeholder
   course numbers (`000`, `1XX` to `6XX`).
3. Drops any course with a section (`SSBSECT`) whose part of term ended in the
   last five years.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SCBCRSE` and `SSBSECT`

## Before you run it

Nothing to set. The window is five years from today, set by
`INTERVAL '5' YEAR`; change that to widen or narrow it.

## Output columns

| Column | Meaning |
|---|---|
| `SCBCRSE_SUBJ_CODE` | Subject code |
| `SCBCRSE_CRSE_NUMB` | Course number |
| `SCBCRSE_CSTA_CODE` | Current catalog status code |

Sorted by subject and course number.

## Assumptions specific to this environment

- **`I` is the inactive course status**, and `000` and `1XX` to `6XX` are
  placeholder course numbers, in this instance.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- New courses that have never been offered are listed too. The query's own
  comment says they still need excluding.
- A course whose latest catalog row is effective in a future term is judged by
  that future row.
- A course with no status code is dropped, since `<> 'I'` is never true for an
  empty value.
- A section with no part-of-term end date does not count as an offering.
