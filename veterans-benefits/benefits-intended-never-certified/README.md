# Benefits Intended, Never Certified (Banner / Oracle SQL)

Lists students who have indicated they intend to use VA education benefits but
have never been VA-certified and have not requested certification for the
current term, and who are either registered for the current term or admitted
for it or a later one. It is an outreach list: these students may not know they need
to request certification.

**File:** `benefits-intended-never-certified.sql` (originally
`OUTREACHindicatedbenefitsnocerts.sql`)

## What it does

1. Starts from students whose VA education benefits indicator is `Y` in
   `GWBMILT`. The indicator comes from the admissions application.
2. Drops anyone with any VA certification on record (`SGRVETN`, any term).
3. Keeps students with enrolled credit hours > 0 in the current term, or whose
   latest admitted entry term (`SARAPPD` decision `AI`, on the same
   application) is the current term or later. A student admitted for the
   current term shows up before they register.
4. Picks an outreach email per student: their active UNCG email (`TEMA`),
   falling back to an active UNCG email listed as EMA only if no TEMA exists.
   This is the same rule as [`rcc-missing`](../rcc-missing/)'s `STUDENT_EMAIL`.
5. Keeps a student with no active UNCG email, and flags them.
6. Drops students who have submitted a Request for Class Certification (RCC)
   this term, matched on their UNCG email (`TEMA` or `EMA`, active or
   inactive) against a pasted list of respondents. A student matched only
   through an address shared with another record is kept and flagged instead,
   since the response may be the other record's.

The RCC matching CTEs are copies of `rcc-missing`'s, each marked "Same as" in
the query. `RCC_ROW_MATCHES` differs on purpose: it is not limited to students
certified before, since nobody on this list has been.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `GWBMILT`, `SPRIDEN`, `SFRSTCR`, `STVRSTS`, `SGRVETN`,
  `GOREMAL`, `SARADAP` and `SARAPPD`
- `GWBMILT` is a local table (the `GW` prefix) fed from the admissions
  application, so another Banner school will need its own source for the
  benefits indicator.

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
| `EMAIL_ADDRESS` | Active UNCG outreach address (TEMA, or EMA if no TEMA), trimmed and lowercased; empty if neither exists |
| `SPRIDEN_LAST_NAME` | Legal last name |
| `SPRIDEN_FIRST_NAME` | Legal first name |
| `CREDIT_HR_SUM` | Current-term enrolled credit hours; empty if not registered |
| `ADMIT_TERM` | Latest entry term with an admit decision (`AI`); empty if none |
| `FLAG` | `RCC MATCH ON SHARED EMAIL - VERIFY` when the student matched the RCC list only through an address shared with another record; `NO UNCG EMAIL - MANUAL CHECK` when there is no active @uncg.edu TEMA or EMA to send to; both, separated by `; `, when both apply; otherwise empty. Same wording as `rcc-missing` |

Sorted with the latest admit term first, then by name. Students with no admit
term sort first.

## Assumptions specific to this environment

- **Term code arithmetic.** Term codes are `YYYYTT`, so `ADMIT_TERM >=
  CURRENT_TERM` means this term or a later one. The comparison is made as text, which
  orders `YYYYTT` codes correctly.
- **`AI` is the admit decision code** in this instance's `SARAPPD`.
- **Email is the only join key to RCC responses.** Email is the only field the
  RCC form validates, so it is the only reliable way back to Banner.
- **Respondents are always @uncg.edu.** The form requires a UNCG Teams login,
  so no domain filter is needed on the match.
- **RCC matching reads every address status**, so a response from an address
  that has since been deactivated still counts. The shared-address check reads
  inactive rows for the same reason.
- **Outreach uses active addresses only** (`GOREMAL_STATUS_IND = 'A'`), since a
  deactivated address is not a valid one to send to.

## Audit notes

Dated, and true of this institution's Banner instance only.

- **Upgrade check, 2026-12.** The upgraded query was compared with the version
  first published. On term `202601` it returned the same rows plus 8 more
  students, none fewer: all 8 have no UNCG email row at all, so the first
  version dropped them, and the upgrade keeps them with the
  `NO UNCG EMAIL - MANUAL CHECK` flag. The email and admit-term changes
  affected no student that term. On the current term the two versions
  returned exactly the same rows.
- **RCC exclusion check, 2026-12.** With the RCC filter added, compared with
  the version before it on a spring term: 5 students dropped, each one who had
  submitted an RCC and was waiting to be certified.

## Known limitations

- The respondent list is pasted by hand before each run; the query does not
  read the form system directly.
- Any `AI` decision on an application counts, even if a later decision on the
  same application changed it.
