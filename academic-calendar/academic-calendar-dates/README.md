# Academic Calendar Dates Query (Banner / Oracle SQL)

Lists every part of term from a starting term onward with its key dates:
start, last day of add/drop, last day to withdraw without academic penalty,
and last day of exams. For parts of term that are not a standard semester
length, it also returns the dates of any break that counts as vacation for
VA purposes.

**File:** `academic-calendar-dates.sql`

## What it does

1. Pairs each part of term's add/drop deadline (`SFRRSTS` status `DD`) with
   its withdrawal deadline (status `DW`).
2. Takes start and end dates from `SOBPTRM`. For part of term `1` in fall
   (`08`) and spring (`01`), the last day of exams is the end date plus 8
   days. Every other part of term ends on its own end date.
3. Drops parts of term whose description contains "Interlink".
4. Reads breaks from `SORTBRK`, the table financial aid maintains, and widens
   each one to the way VA counts it. A break that starts on a Monday starts
   the Sunday before. A break that ends on a Friday or Saturday ends on the
   Sunday after.
5. Attaches a break to a part of term only when the part of term is
   non-standard, meaning outside 15–19 weeks long, and at least 7 days of the
   widened break fall inside it. The break dates are clipped to the part of
   term's start and last day of exams.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SFRRSTS`, `SOBPTRM`, `STVPTRM`, `STVTERM` and `SORTBRK`
- No student data: the query reads only term, part-of-term and break tables

## Before you run it

**Set the starting term.** Edit `>= '202508'` in the `pot` CTE (Banner
`YYYYTT` format). Every term from that one onward is returned.

## Output columns

| Column | Meaning |
|---|---|
| `TERM_CODE` | Banner term code |
| `SEMESTER` | Term description, from `STVTERM` |
| `PART_OF_TERM` | `POT`, the part-of-term code and its description |
| `START_DATE` | Part of term start date, from `SOBPTRM` |
| `LAST_DAY_ADD_DROP` | End date of the `DD` registration status |
| `LAST_DAY_W_NO_ACAD_PENALTY` | End date of the `DW` registration status |
| `LAST_DAY_OF_EXAMS` | Part of term end date, plus 8 days for fall and spring part of term `1` |
| `VACATION_START` | Start of a qualifying break, widened to VA's count; empty when none applies |
| `VACATION_END` | End of a qualifying break, widened to VA's count; empty when none applies |

## Assumptions specific to this environment

- **Registration status codes.** `DD` marks the last day of add/drop and `DW`
  the last day to withdraw without academic penalty at this institution.
- **Exam window.** Fall and spring part of term `1` has its own exam window
  after classes end, which the other parts of term do not use. The 8 days is
  this institution's window.
- **Interlink.** Interlink was a separate program the university offered,
  not for enrolled students, so its parts of term are left out.
- **Breaks come from financial aid.** `SORTBRK` is maintained by financial
  aid. The query widens those dates to VA's count; it does not add breaks
  that are missing from the table.

## Audit notes

None recorded yet.

## Known limitations

- The starting term is hardcoded rather than set with `DEFINE`.
- A part of term that overlaps two qualifying breaks returns one row per
  break.
- `PART_OF_TERM` sorts as text, so `POT 10` comes before `POT 2`.
- The `NOT LIKE '%Interlink%'` test also drops any part of term with no
  description in `STVPTRM`.
