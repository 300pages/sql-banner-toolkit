# Student Schedules for VA Audits (Banner / Oracle SQL)

Lists the full registered schedule, across every term, for a list of students,
with meeting days, times and rooms. Used for VA audits: it pulls the
schedules for the auditors' sample list of students.

**File:** `audit-student-schedules.sql` (originally `AUDITstudentschedule.sql`)

## What it does

1. Takes the listed students' enrolled registrations (`SFRSTCR` rows whose
   status counts toward enrollment in `STVRSTS`), in every term.
2. Drops terms in which the student's record type is early college (`STYP`
   `H`).
3. Adds section details from `SSBSECT` and meeting times from `SSRMEET`.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SFRSTCR`, `SPRIDEN`, `STVRSTS`, `SSBSECT`, `SSRMEET` and
  `SGBSTDN`
- The function `F_GET_SGBSTDN_ROWID`, which returns the student record in
  effect for a term. Check that it exists in your instance.

## Before you run it

1. **Paste the student IDs.** Replace the placeholder in
   `SPRIDEN_ID IN ('000000000')` with the audited students' Banner IDs, quoted
   and comma-separated.
2. **Leave the term line commented out.** The comment on it says why: the
   audit needs every term's schedule.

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
| `MEETING_DAYS` | Meeting days run together, e.g. `MW`; empty for no set meeting time |
| `START_TIME` | Meeting start time (`HHMM`) |
| `END_TIME` | Meeting end time (`HHMM`) |
| `BUILDING` | Building code |
| `ROOM` | Room code |
| `STATUS` | Registration status code |
| `STATUS_DESCRIPTION` | Registration status description |

Sorted by name, term, part of term, subject and course number.

## Assumptions specific to this environment

- **`H` is the early college student type** in this instance.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- A section with more than one meeting pattern (for example a lecture and a
  lab) gives one row per meeting, each repeating the credit hours.
- A term with no student record (`SGBSTDN`) for the student, or one with no
  student type, is dropped rather than shown.
- `COALESCE(..., '')` in `MEETING_DAYS` does nothing in Oracle, where an empty
  string is null. The concatenation still skips missing days, so the result is
  right.
