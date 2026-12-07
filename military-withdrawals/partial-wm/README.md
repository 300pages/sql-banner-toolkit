# Partial Military Withdrawals (Banner / Oracle SQL)

Finds terms in which a student has a military withdrawal grade (`WM`) in some
courses and a different final grade in others. UNCG's catalog lists `WM` as a
full-term military withdrawal, so a term with `WM` in only some courses is out
of pattern. It may be a legitimate mix (the policy for students called to
active duty also offers early final exams or an incomplete), or a grade to
check.

**File:** `partial-wm-terms.sql` (originally `partialWM.sql`): the list of
students and terms.

A version that adds each course's registration dates is planned to join it in
this folder as `partial-wm.sql`, and the two to become one query under that
name.

## What it does

1. Narrows to students with a `WM` final grade in any term (`SHRTCKG`).
2. For each of their courses, takes the latest grade row (highest
   `SHRTCKG_SEQ_NO` per term and course).
3. Labels each course's final grade `wm` or `ot` (other).
4. Keeps the student and term pairs that have both a `wm` and an `ot` course.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SHRTCKG` and `SPRIDEN`
- `WM` is this instance's military withdrawal grade code.

## Before you run it

Nothing to set: it covers every term on record.

## Output columns

| Column | Meaning |
|---|---|
| `SPRIDEN_ID` | Banner ID |
| `SHRTCKG_TERM_CODE` | Term with both a `WM` and another final grade |

Sorted with the latest term first.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- Grades are labelled with `CASE WHEN`. The planned replacement is
  `DECODE(SHRTCKG_GRDE_CODE_FINAL, 'WM', 'wm', 'ot')`, which is equivalent.
- A course with no final grade yet counts as `ot`, so a term still in progress
  with one `WM` course and ungraded others is listed.
- There is no `SPRIDEN_CHANGE_IND` filter, so a student with an earlier ID on
  record appears once per ID.
