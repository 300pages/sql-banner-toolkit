# No Registration After Certification (Banner / Oracle SQL)

Lists students VA-certified for a term who now have no enrolled credit hours in
it, usually because they dropped everything after being certified. Their
certifications need adjusting.

**File:** `no-registration-after-cert.sql` (originally
`REPORTcertifiedcurrentnoreg.sql`)

## What it does

1. Takes every VA certification for the term (`SGRVETN`).
2. Sums each student's enrolled credit hours for the term (`SFRSTCR` rows
   whose status counts toward enrollment in `STVRSTS`).
3. Keeps students whose sum is zero or who have no enrolled registration.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SGRVETN`, `SFRSTCR`, `STVRSTS`, `SPRIDEN` and `STVVETC`

## Before you run it

1. **Set the term.** Edit the `DEFINE CURRENT_TERM` line at the top (Banner
   `YYYYTT` format, e.g. `202601`).
2. **Run the whole script with F5 (Run Script), not Ctrl+Enter.** `DEFINE`
   only takes effect when the script is run as a script.

## Output columns

| Column | Meaning |
|---|---|
| `UNCG_ID` | Banner ID |
| `LAST_NAME` | Legal last name |
| `FIRST_NAME` | Legal first name |
| `CREDIT_HR_SUM` | Enrolled credit hours for the term: empty if no enrolled registration, otherwise 0 |
| `CERT_HRS` | Hours on the certification |
| `TERM` | Certified term |
| `BENEFIT` | Benefit chapter of the certification |

Sorted by name.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- `&&CURRENT_TERM` is compared unquoted with text term columns. SQL Developer
  substitutes the bare number and Oracle converts implicitly, so it runs, but
  the comparison is numeric rather than text.
- A student with more than one certification row for the term (for example two
  benefit chapters) appears once per row.
