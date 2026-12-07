# Partial Military Withdrawals (Banner / Oracle SQL)

Finds terms in which a student has a military withdrawal grade (`WM`) in some
courses and a different final grade in others. UNCG's catalog lists `WM` as a
full-term military withdrawal, so a term with `WM` in only some courses is out
of pattern. It may be a legitimate mix (the policy for students called to
active duty also offers early final exams or an incomplete), or a grade to
check.

**Files:**

- `partial-wm.sql` (originally `partialWMwitheffectivedates.sql`): the
  students and terms, with each course's final grade and registration dates.
  **It does not run as written** (see Known limitations).
- `partial-wm-terms.sql` (originally `partialWM.sql`): the list of students and
  terms only. It runs.

The two are planned to become one query, `partial-wm.sql`; `partial-wm-terms.sql`
will then be removed. Until `partial-wm.sql` is fixed, use
`partial-wm-terms.sql`.

## What they do

Both start the same way:

1. Narrow to students with a `WM` final grade in any term (`SHRTCKG`).
2. For each of their courses, take the latest grade row (highest
   `SHRTCKG_SEQ_NO` per term and course).
3. Label each course's final grade `wm` or `ot` (other).
4. Keep the student and term pairs that have both a `wm` and an `ot` course.

`partial-wm-terms.sql` stops there. `partial-wm.sql` goes on to join each of
those terms' registrations (`SFRSTCR`) to the academic history course and grade
(`SHRTCKN`, `SHRTCKG`), to show each course's final grade beside its
registration activity date, status and status date.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SHRTCKG` and `SPRIDEN`; `partial-wm.sql` also reads `SFRSTCR`
  and `SHRTCKN`
- `WM` is this instance's military withdrawal grade code.

## Before you run it

Nothing to set: both cover every term on record.

## Output columns

`partial-wm.sql`, as intended (it does not run yet):

| Column | Meaning |
|---|---|
| `SFRSTCR_TERM_CODE` | Term |
| `SPRIDEN_ID` | Banner ID |
| `SFRSTCR_CRN` | Section CRN |
| `SFRSTCR_SUBJ_CODE` | Subject code |
| `SFRSTCR_CRSE_NUMB` | Course number |
| `SHRTCKG_GRDE_CODE_FINAL` | Final grade |
| *(unaliased)* | Registration activity date, `MM/DD/YYYY` |
| `SFRSTCR_RSTS_CODE` | Registration status code |
| *(unaliased)* | Registration status date, `MM/DD/YYYY` |

Sorted by term, then Banner ID.

`partial-wm-terms.sql`:

| Column | Meaning |
|---|---|
| `SPRIDEN_ID` | Banner ID |
| `SHRTCKG_TERM_CODE` | Term with both a `WM` and another final grade |

Sorted with the latest term first.

## Audit notes

None recorded for these queries.

## Known limitations

These describe the queries as written; none has been fixed yet.

- `partial-wm.sql` fails with ORA-00979 (not a GROUP BY expression): its last
  `GROUP BY list.spriden_id` groups by one column while eight others are
  selected without an aggregate. Beyond that:
  - Its `SHRTCKG` join matches `SHRTCKN_SEQ_NO = SHRTCKG_SEQ_NO`, where
    `SHRTCKG_TCKN_SEQ_NO` is meant.
  - `final` is joined on student and term only, so every course's latest
    sequence number is matched against every registration row.
  - The two dates are unaliased `TO_CHAR` expressions.
  - The `list` CTE has an `ORDER BY`, which has no effect there.
  - Commented-out `SFRSTCA` conditions are left in place.
- Both label grades with `CASE WHEN`. The planned replacement is
  `DECODE(SHRTCKG_GRDE_CODE_FINAL, 'WM', 'wm', 'ot')`, which is equivalent.
- A course with no final grade yet counts as `ot`, so a term still in progress
  with one `WM` course and ungraded others is listed.
- There is no `SPRIDEN_CHANGE_IND` filter, so a student with an earlier ID on
  record appears once per ID.
