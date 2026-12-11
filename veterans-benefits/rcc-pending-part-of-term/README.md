# RCC Pending Part-of-Term Check (Banner / Oracle SQL)

Takes students who have submitted a Request for Class Certification (RCC) but
are not yet certified for the term, and shows their registered hours broken
down by part of term and level. The point is to spot part-of-term problems
worth reaching out about before certifying, such as hours that sit only in a
later session.

**File:** `rcc-pending-part-of-term.sql` (originally `OUTREACHpartofterm.sql`)

## What it does

1. Matches the pasted list of RCC respondents to Banner on their UNCG email
   (`TEMA` or `EMA`, active or inactive), trimmed and lowercased on both sides.
2. Separates matches on an address that belongs to one student from matches
   on an address shared with another record. Both are kept; the shared ones
   are flagged. Each student is counted once, however many address rows
   matched.
3. Takes the term's enrolled registrations (`SFRSTCR` rows whose status counts
   toward enrollment in `STVRSTS`) for those students.
4. Drops students already certified for the term (`SGRVETN`).
5. Sums credit hours per student, part of term and level.

The matching CTEs are copies of [`rcc-missing`](../rcc-missing/)'s, each
marked "Same as" in the query. `RCC_ROW_MATCHES` differs on purpose: it is not
limited to students certified before, since a respondent may be a first-time
VA student.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SFRSTCR`, `SSBSECT`, `STVRSTS`, `SPRIDEN`, `GOREMAL` and
  `SGRVETN`

## Before you run it

1. **Set the term in `PARAMS`.** It is the first thing in the query, right
   after `WITH` (Banner `YYYYTT` format, e.g. `202601`). Nothing asks for it:
   the query runs whatever term the file holds.
2. **Paste the RCC respondent list, in two parts.** One list takes at most 999
   values (1,000 or more fails with `ORA-00939: too many arguments for
   function`), so `RCC_RESPONDENTS` has two marked paste spots. Each takes a
   comma-separated, single-quoted list of email addresses in brackets (the
   query trims and lowercases them). The same Excel formulas as `rcc-missing`
   build each part from a column of addresses, rows 1 to 999 and rows 1000 to
   1998:

   ```
   ="('" & LOWER(TEXTJOIN("','", TRUE, Responses!D1:D999)) & "')"
   ="('" & LOWER(TEXTJOIN("','", TRUE, Responses!D1000:D1998)) & "')"
   ```

   With fewer than 999 rows, the second formula gives `('')`; paste it or
   leave the placeholder, since an empty value matches nobody. Together the
   two parts hold 1,998 rows, the header included.
3. **Run it.** Ctrl+Enter (Run Statement) gives a grid that can be exported
   to a spreadsheet; F5 (Run Script) gives text. The run notes and header
   comments sit inside the statement, so Ctrl+Enter works wherever the
   cursor is.

## Output columns

| Column | Meaning |
|---|---|
| `SPRIDEN_ID` | Banner ID |
| `SSBSECT_PTRM_CODE` | Part-of-term code of the sections |
| `SFRSTCR_LEVL_CODE` | Level the hours are registered at |
| `TOTAL_CREDIT_HOURS` | Credit hours for that student, part of term and level |
| `FLAG` | `RCC MATCH ON SHARED EMAIL - VERIFY` when the student matched only through an address shared with another record, so the response may be the other record's; otherwise empty. Same wording as `rcc-missing` |

One row per student, part of term and level, sorted by ID and part of term.

## Assumptions specific to this environment

- **Email is the only join key.** Email is the only field the RCC form
  validates, so it is the only reliable way back to Banner.
- **Respondents are always @uncg.edu.** The form requires a UNCG Teams login,
  so no domain filter is needed on the match.
- **RCC matching reads every address status.** There is no
  `GOREMAL_STATUS_IND` filter, so a response from an address that has since been
  deactivated still matches. That is the intended rule for RCC matching, and
  the shared-address check reads inactive rows for the same reason.

## Audit notes

Dated, and true of this institution's Banner instance only.

- **Upgrade check, 2026-12.** The upgraded query was compared with the version
  first published, on the first four columns. They returned exactly the same
  rows: the `EMA` matching, the trimming and the double-count fix changed no
  student's hours that term.

## Known limitations

- The respondent list is pasted by hand before each run; the query does not
  read the form system directly.
- It shows hours only. Whether they add up to full-time for the student's
  level is left to the reader.
