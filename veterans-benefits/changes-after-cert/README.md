# Registration Changes After Certification (Banner / Oracle SQL)

Lists every registration change made in a term by students VA-certified for
it, with the certification date beside each change. Changes on or after the
certification date may need the certification amended; an Excel formula marks
them for review.

**File:** `changes-after-cert.sql` (originally `REPORTupgradedaudit.sql`)

It is a version, run straight from Banner, of the registration changes (Audit
Trail) report that ITS provides.

The query returns *all* the term's changes for certified students, not only
the ones after certification. The review marking happens in Excel (see
**Before you run it**).

## What it does

1. Reads the registration audit table (`SFRSTCA`) for the term, keeping only
   changes that took effect (`SFRSTCA_SOURCE_CDE = 'BASE'`), not attempts.
2. Keeps students with a VA certification for the term (`SGRVETN`).
3. Adds names, the benefit chapter, part of term, course, campus, schedule type,
   registration status, hours and the activity, certification and effective
   dates.
4. Sorts the changes in the order they were made.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SFRSTCA`, `SPRIDEN`, `SGRVETN`, `STVVETC`, `SSBSECT`,
  `STVPTRM`, `STVTERM`, `STVRSTS`, `SPBPERS`, `STVSCHD` and `SCBCRSE`

## Before you run it

1. **Set the term.** Edit the `DEFINE CURRENT_TERM` line at the top (Banner
   `YYYYTT` format, e.g. `202601`).
2. **Run the whole script with F5 (Run Script), not Ctrl+Enter.** `DEFINE`
   only takes effect when the script is run as a script.
3. **Mark the changes to review in Excel.** The comment after `CERT_DATE` gives
   the formula for an added column: `Review` when the certification date (column
   S) is on or before the activity date (column R), otherwise `Clear`.

## Output columns

| Column | Meaning |
|---|---|
| `STUDENT_ID` | Banner ID |
| `PREFERRED_FIRST_NAME` | Preferred first name, from `SPBPERS` |
| `LEGAL_FIRST_NAME` | Legal first name |
| `MIDDLE_NAME` | Middle name or initial |
| `LAST_NAME` | Legal last name |
| `SUFFIX` | Name suffix |
| `CONFIDENTIALITY_IND` | Banner confidentiality flag |
| `VETERAN_DESCRIPTION` | Benefit chapter of the certification |
| `TERM_DESC` | Term description |
| `PART_OF_TERM` | Part-of-term description |
| `CRN` | Section CRN |
| `COURSE` | Subject, number and section, e.g. `ABC 101-01` |
| `COURSE_CAMPUS` | Campus on the registration change (not the section's current campus, which can change) |
| `COURSE_TYPE` | Schedule type description |
| `REGISTRATION_STATUS` | Registration status description after the change |
| `MESSAGE` | Registration message on the change |
| `CREDIT_HOURS` | Credit hours after the change |
| `ACTIVITY_DATE` | Date the change was made |
| `CERT_DATE` | Date of the term's VA certification |
| `EFFECTIVE_DATE` | Date the registration status took effect |
| `COURSE_TITLE` | Section title, or the catalog title if the section has none |

Sorted by when each change was made, oldest first.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- The Excel formula in the comment has an extra closing bracket:
  `=IF(S2<=R2, "Review", "Clear"))`. Drop the last `)` when pasting it.
- `&&CURRENT_TERM` is compared unquoted with text term columns. SQL Developer
  substitutes the bare number and Oracle converts implicitly, so it runs, but
  the comparison is numeric rather than text.
- A student with more than one certification row for the term (for example two
  benefit chapters) has every change listed once per row.
- Commented-out columns (term code, error flag, part-of-term dates) are left in
  place.
