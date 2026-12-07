# Online Versus Campus Hours (Banner / Oracle SQL)

Compares students' online hours (campus `O`) with their main-campus hours
(campus `G`), term by term since Fall 2005, five different ways.

**File:** `online-hours-ratio.sql` (originally `onlineration.sql`)

## What it does

The file holds five statements. Each one first adds up every enrolled student's
`G` and `O` hours for each term (`SFRSTCR` rows whose status counts toward
enrollment in `STVRSTS`), keeps students with some `G` hours, then summarises
by term.

| # | Terms | Students counted | Result |
|---|---|---|---|
| 1 | All | Any `G` hours | Average per-student ratio of `O` to `G` hours |
| 2 | Fall and spring | `G` hours and 12+ hours in total | Average per-student ratio of `O` to `G` hours |
| 3 | Fall and spring | `G` hours and 12+ hours in total | Total `O` hours divided by total `G` hours |
| 4 | Fall and spring | `G` hours and 12+ hours in total | Share of students with more `O` than `G` hours |
| 5 | Summer | `G` hours and 6+ hours in total | Share of `G` and `O` hours that are `O` |

Summer is any term code ending `05`.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SFRSTCR` and `STVRSTS`

## Before you run it

1. **Run the whole script with F5 (Run Script).** Each statement opens its own
   result tab.

The start term, `200508`, is set in each statement.

## Output columns

Every statement returns `TERM` and `STUDENT_COUNT`, then one result column:

| # | Result column | Meaning |
|---|---|---|
| 1 | `AVG_O_TO_G_HR_RATIO` | Average of each student's `O` hours divided by `G` hours |
| 2 | `AVG_O_TO_G_HR_RATIO` | The same, for full-time fall and spring students |
| 3 | `WEIGHTED_O_TO_G_HR_RATIO` | All `O` hours divided by all `G` hours |
| 4 | `PCT_MAJORLY_ONLINE` | Fraction (0 to 1) of students with more `O` than `G` hours |
| 5 | `PCT_ONLINE_HOURS` | Fraction (0 to 1) of summer `G` and `O` hours that are `O` |

All sorted by term.

## Assumptions specific to this environment

- **`G` is the main campus and `O` is online** in this instance; term codes
  ending `05` are summer.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- Every statement drops students with no `G` hours, so fully online students
  are never counted, and `STUDENT_COUNT` is not all students.
- Hours at campuses other than `G` and `O` count toward the 12-hour and 6-hour
  thresholds but not toward either side of the ratio.
- The `PCT_` columns are fractions, not percentages.
- All five use `CASE WHEN`. The hour sums can become `DECODE` exactly; the ratio
  test in the first statement is never false (its `HAVING` already requires
  `G` hours), and the fourth statement's comparison of two columns is not a
  `DECODE` case.
- The start term is repeated in all five statements rather than set once.
