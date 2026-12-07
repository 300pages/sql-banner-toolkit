# Registration Changes for One Student (Banner / Oracle SQL)

Lists every registration change that took effect for one student, in every
term, with all three dates Banner keeps for it: when the course was added, when
the change was entered and when it took effect.

**File:** `registration-changes.sql` (originally
`STUDENTSPECIFICaudittrailfulldates.sql`)

Related: [`changes-after-cert`](../../veterans-benefits/changes-after-cert/) and
[`changes-backdated`](../../veterans-benefits/changes-backdated/) read the same
audit table for every certified student.

## What it does

1. Reads the registration audit table (`SFRSTCA`) for one Banner ID, keeping
   only changes that took effect (`SFRSTCA_SOURCE_CDE = 'BASE'`), not attempts.
2. Adds the course subject and number from `SSBSECT`.
3. Sorts the newest change first.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SFRSTCA`, `SPRIDEN` and `SSBSECT`

## Before you run it

1. **Enter the student.** Replace the placeholder in `SPRIDEN_ID = '000000000'`
   with their Banner ID.

## Output columns

| Column | Meaning |
|---|---|
| `SFRSTCA_PIDM` | Banner's internal person key (PIDM) |
| `SFRSTCA_TERM_CODE` | Term code |
| `SFRSTCA_CRN` | Section CRN |
| `SFRSTCA_ADD_DATE` | Date the course was first added |
| `SFRSTCA_ACTIVITY_DATE` | Date the change was entered |
| `SFRSTCA_RSTS_CODE` | Registration status code after the change |
| `SFRSTCA_RSTS_DATE` | Date the registration status took effect |
| `SFRSTCA_SOURCE_CDE` | Source of the row; always `BASE` here |
| `SFRSTCA_CURRENT_TIME` | Timestamp of the audit row |
| `SSBSECT_SUBJ_CODE` | Subject code |
| `SSBSECT_CRSE_NUMB` | Course number |

Sorted by `SFRSTCA_ACTIVITY_DATE`, newest first.

The output includes the PIDM, so treat it as internal.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- It returns the PIDM, which nobody reading the output needs; the Banner ID is
  enough.
- `SFRSTCA_SOURCE_CDE` is always `BASE` after the filter, so that column carries
  no information.
- Changes entered on the same day sort in no fixed order, since the sort is on
  the activity date rather than `SFRSTCA_CURRENT_TIME`.
