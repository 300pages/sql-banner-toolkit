# Academic Standing for One Student (Banner / Oracle SQL)

Lists one student's end-of-term academic standing history, to apply VA's
academic progress rules to that student. A broader check across students is
planned but not written yet.

**File:** `academic-standing.sql` (originally
`STUDENTSPECIFICacademicstanding(endofterm).sql`)

## What it does

Reads the student's term records (`SHRTTRM`) and returns each term's progress
evaluation and combined academic standing, with dates and the standing's
description (`STVCAST`).

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SHRTTRM`, `SPRIDEN` and `STVCAST`

## Before you run it

1. **Enter the student.** Replace the placeholder in `SPRIDEN_ID='000000000'`
   with their Banner ID.

## Output columns

| Column | Meaning |
|---|---|
| `SHRTTRM_TERM_CODE` | Term code |
| `SHRTTRM_PREV_CODE` | Progress evaluation code |
| `SHRTTRM_PREV_DATE` | Date of the progress evaluation |
| `SHRTTRM_CAST_CODE` | Combined academic standing code |
| `SHRTTRM_CAST_DATE` | Date of the combined academic standing |
| `STVCAST_DESC` | Description of the combined academic standing |

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- There is no `ORDER BY`, so terms come back in no fixed order.
- The join to `STVCAST` is an inner join, so a term with no combined academic
  standing is left out rather than shown empty.
