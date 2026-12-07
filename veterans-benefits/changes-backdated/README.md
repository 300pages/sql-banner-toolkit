# Backdated Registration Changes After Certification (Banner / Oracle SQL)

Lists registration changes made after a term's VA certification whose effective
date differs from the day they were entered: changes backdated to take effect
earlier. It covers every term since 2019 because the concern is a change
backdated far enough to land in a term nobody is running the change reports for
any more, so it would never be reviewed.

**File:** `changes-backdated.sql` (originally `retroactivity.sql`)

The backdating rule (activity date differing from the registration status date)
came out of troubleshooting the registration changes report from ITS. That
report showed the effective date as the activity date, so a change entered after
certification but backdated to before it looked as if it had happened before
certification, and slipped past the filters meant to catch it. ITS has since
fixed the report; this query keeps the rule to catch backdated changes in older
terms. The troubleshooting query is not published here.

Related: [`changes-after-cert`](../changes-after-cert/) lists every change in
one term for certified students; this one looks only for backdated changes,
across every term since 2019.

## What it does

1. Reads the registration audit table (`SFRSTCA`), keeping only changes that
   took effect (`SFRSTCA_SOURCE_CDE = 'BASE'`), and works out each row's
   previous status and hours for the same student, term and CRN.
2. Keeps students with a VA certification for that term (`SGRVETN`), for terms
   after `201908`.
3. Keeps changes entered after the certification date whose effective date
   (`SFRSTCA_RSTS_DATE`) falls on a different day from the entry date.
4. Drops rows where neither the status nor the hours changed, such as a grade
   posting.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SFRSTCA`, `SGRVETN`, `SPRIDEN`, `STVRSTS`, `STVTERM`,
  `SSBSECT` and `STVPTRM`

## Before you run it

Nothing to set: it covers every term after `201908`. Change that value in the
`WHERE` clause to narrow it.

## Output columns

| Column | Meaning |
|---|---|
| `STUDENT_ID` | Banner ID |
| `TERM_DESC` | Term description |
| `PART_OF_TERM` | Part-of-term description |
| `CRN` | Section CRN |
| `RSTS_CODE` | Registration status code after the change |
| `REGISTRATION_STATUS` | Registration status description |
| `CREDIT_HOURS` | Credit hours after the change |
| `MESSAGE` | Registration message on the change |
| `DATA_ORIGIN` | Where the change came from |
| `USER_ID` | Banner user who made the change |
| `ACTIVITY_DATE` | Date and time the change was entered |
| `EFFECTIVE_DATE` | Date the registration status took effect |
| `CERT_DATE` | Date of the term's VA certification |

Sorted by when each change was made, oldest first.

`USER_ID` names staff accounts, so treat the output as internal.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- The start term `201908` is hardcoded.
- The comment says "after last cert", but each change is compared with every
  certification row for its term. A student with more than one (for example two
  benefit chapters) can have a change listed once per row.
- The previous status and hours are worked out among `BASE` rows only, so a
  change is compared with the last change that took effect, not the last
  attempt.
