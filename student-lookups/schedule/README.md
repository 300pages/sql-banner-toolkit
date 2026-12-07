# Schedule for One Student (Banner / Oracle SQL)

Lists one student's full registered schedule across every term, with course,
section, hours, campus, instructional method and dates.

**File:** `schedule.sql` (originally `STUDENTSPECIFICschedule.sql`)

[`audit-student-schedules`](../../veterans-benefits/audit-student-schedules/)
does the same for a list of students and adds meeting days, times, buildings and
rooms. The two are kept separate on purpose: that one is a VA audit report.

## What it does

1. Takes the student's enrolled registrations (`SFRSTCR` rows whose status
   counts toward enrollment in `STVRSTS`), in every term.
2. Drops terms in which the student's record type is early college (`STYP`
   `H`).
3. Adds section details from `SSBSECT` and meeting dates from `SSRMEET`.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SFRSTCR`, `SPRIDEN`, `STVRSTS`, `SSBSECT`, `SSRMEET` and
  `SGBSTDN`
- The function `F_GET_SGBSTDN_ROWID`, which returns the student record in
  effect for a term. Check that it exists in your instance.

## Before you run it

1. **Enter the student.** Replace the placeholder in `SPRIDEN_ID = '000000000'`
   with their Banner ID.
2. **Leave the term line commented out.** The comment on it says why: the
   lookup is meant to return every term.

## Output columns

| Column | Meaning |
|---|---|
| `UNCG_ID` | Banner ID |
| `LAST_NAME` | Legal last name |
| `FIRST_NAME` | Legal first name |
| `SEMESTER` | Term code |
| `PART_OF_TERM` | Part-of-term code |
| `CRN` | Section CRN |
| `SUBJECT` | Subject code |
| `COURSE` | Course number |
| `SECTION` | Section number |
| `CREDIT_HRS` | Registered credit hours |
| `INSTRUCTION` | Instructional method code |
| `CAMPUS` | Section campus code |
| `START_DATE` | Meeting start date |
| `END_DATE` | Meeting end date |
| `STATUS` | Registration status code |
| `STATUS_DESCRIPTION` | Registration status description |

Sorted by term, part of term, subject and course number.

## Assumptions specific to this environment

- **`H` is the early college student type** in this instance.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- A section whose meeting rows have different dates gives one row per date
  range; `DISTINCT` collapses only identical rows.
- A term with no student record (`SGBSTDN`) for the student, or one with no
  student type, is dropped rather than shown.
