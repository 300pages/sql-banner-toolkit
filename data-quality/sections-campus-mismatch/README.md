# Section Campus Mismatch (Banner / Oracle SQL)

Lists future sections whose campus code differs from the campus of the building
they meet in, so they can be fixed before the term starts.

**File:** `sections-campus-mismatch.sql` (originally
`sectioncampusmismatchlocationcampus.sql`)

## What it does

1. Takes sections (`SSBSECT`) whose part of term starts after today.
2. Finds the building each meeting is in (`SSRMEET`) and that building's campus
   (`SLBBLDG`).
3. Keeps meetings where the section's campus and the building's campus differ.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SSBSECT`, `SSRMEET` and `SLBBLDG`

## Before you run it

Nothing to set: it checks every section that has not started yet.

## Output columns

| Column | Meaning |
|---|---|
| `SSBSECT_CRN` | Section CRN |
| `SSBSECT_TERM_CODE` | Term code |
| `SSBSECT_CAMP_CODE` | Campus on the section |
| `SLBBLDG_CAMP_CODE` | Campus of the building it meets in |
| `SSBSECT_SUBJ_CODE` | Subject code |
| `SSBSECT_CRSE_NUMB` | Course number |
| `SSBSECT_SEQ_NUMB` | Section number |

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- A section with several meeting rows in mismatched buildings appears once per
  row.
- Sections with no building, or a building with no campus, are not checked: the
  comparison in the `WHERE` turns the left joins into inner ones.
- There is no `ORDER BY`.
