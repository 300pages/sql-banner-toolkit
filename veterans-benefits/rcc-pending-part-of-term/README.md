# RCC Pending Part-of-Term Check (Banner / Oracle SQL)

Takes students who have submitted a Request for Class Certification (RCC) but
are not yet certified for the term, and shows their registered hours broken
down by part of term and level. The point is to spot part-of-term problems
worth reaching out about before certifying, such as hours that sit only in a
later session.

**File:** `rcc-pending-part-of-term.sql` (originally `OUTREACHpartofterm.sql`)

## What it does

1. Takes the term's enrolled registrations (`SFRSTCR` rows whose status counts
   toward enrollment in `STVRSTS`).
2. Keeps students whose UNCG email (`TEMA`) is in a pasted list of RCC
   respondents.
3. Drops students already certified for the term (`SGRVETN`).
4. Sums credit hours per student, part of term and level.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SFRSTCR`, `SSBSECT`, `STVRSTS`, `SPRIDEN`, `GOREMAL` and
  `SGRVETN`

## Before you run it

1. **Set the term.** It is hardcoded as `'202601'` in two places (the
   registration filter and the certified-students subquery). Change both.
2. **Paste the respondent emails.** Replace the placeholder in
   `LOWER(GOREMAL_EMAIL_ADDRESS) IN ('student@uncg.edu')` with the RCC
   respondents' addresses, lowercased, quoted and comma-separated.

## Output columns

| Column | Meaning |
|---|---|
| `SPRIDEN_ID` | Banner ID |
| `SSBSECT_PTRM_CODE` | Part-of-term code of the sections |
| `SFRSTCR_LEVL_CODE` | Level the hours are registered at |
| `TOTAL_CREDIT_HOURS` | Credit hours for that student, part of term and level |

One row per student, part of term and level, sorted by ID and part of term.

## Assumptions specific to this environment

- **Email is the only join key.** Email is the only field the RCC form
  validates, so it is the only reliable way back to Banner.
- **Respondents are always @uncg.edu.** The form requires a UNCG Teams login,
  so only `TEMA` addresses are checked.
- **RCC matching reads every address status.** There is no
  `GOREMAL_STATUS_IND` filter, so a response from an address that has since been
  deactivated still matches. That is the intended rule for RCC matching.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- The term is hardcoded rather than set once with `DEFINE`.
- Only `TEMA` addresses are matched, not `EMA`. [`rcc-missing`](../rcc-missing/)
  matches both.
- If a student has the same matching address on two `TEMA` rows (for example an
  active and an inactive one), each registration is counted twice and
  `TOTAL_CREDIT_HOURS` doubles.
- Pasted addresses are not trimmed, so a stray space stops a match.
- The respondent list is pasted by hand before each run; the query does not
  read the form system directly.
