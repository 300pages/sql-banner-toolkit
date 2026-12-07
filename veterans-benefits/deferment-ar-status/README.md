# Deferment and AR Status Query (Banner / Oracle SQL)

Lists VA benefits students certified within the last two academic years
(including the current term or a later one already on file) who are
registered for the current term and not yet cleared by Accounts Receivable.
For each one it shows whether they have submitted a Request for Class
Certification (RCC) and, if so, whether they asked for a payment plan
(deferment).

**File:** `deferment-ar-status.sql` (originally
`prevcert_ARnotY_RCCstatus_defermentplan.sql`)

Shares most of its CTEs with [`rcc-missing`](../rcc-missing/), which is the
reference version of them. The two differ on purpose: this query keeps
students already certified for the current term, and it reports RCC
respondents instead of excluding them.

## What it does

1. Builds the population: every student ever VA-certified (`SGRVETN`).
2. Keeps only students whose most recent certification is within the last two
   academic years (`CURRENT_TERM - 200`), or is for a later term.
3. Narrows to students registered with credit hours > 0 in the current term.
4. Keeps only students whose AR indicator for the current term is not `Y`
   (Accepted), including students with no `SFBETRM` row for the term.
5. Picks an outreach email per student: their active UNCG email (`TEMA`),
   falling back to an active UNCG email listed as EMA only if no TEMA exists.
6. Matches a pasted list of RCC respondents (email and payment plan answer) to
   the students' active TEMA/EMA addresses. `RCC_SUBMITTED` says whether a
   match was found; `PAYMENT_PLAN_REQUESTED` carries the answer.
7. Flags (`FLAG`) a match that came only from an address shared with another
   person's Banner record.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SGRVETN`, `SFRSTCR`, `STVRSTS`, `GOREMAL`, `SFBETRM`,
  `STVVETC`, `SPRIDEN` and `SPBPERS`
- Excel 365 for the formula that builds the pasted rows (it uses `LET`,
  `FILTER` and `SEQUENCE`)

## Before you run it

1. **Set the term.** Edit the `DEFINE CURRENT_TERM` line near the top
   (Banner `YYYYTT` format, e.g. `202608`).
2. **Paste the RCC respondent rows.** `RCC_RESPONDENTS` takes one
   `SELECT 'email', 'Yes' FROM DUAL` row per response, joined with
   `UNION ALL`. The comment above it holds an Excel formula that builds these
   rows from the Responses sheet (email in column D, payment plan answer in
   column AA, reduced to Yes or No). Replace the two placeholder rows with its
   output. The last row must not end with `UNION ALL`.
3. **Run the whole script with F5 (Run Script), not Ctrl+Enter.** `DEFINE`
   only takes effect when the script is run as a script.

## Output columns

| Column | Meaning |
|---|---|
| `STUDENT_ID` | Banner ID |
| `EMAIL_ADDRESS` | Active UNCG outreach address (TEMA, or EMA if no TEMA); empty if neither exists |
| `LEGAL_LAST_NAME` | Legal name, from `SPRIDEN` |
| `LEGAL_FIRST_NAME` | Legal name, from `SPRIDEN` |
| `PREFERRED_NAME` | Preferred first name, from `SPBPERS` |
| `SFBETRM_AR_IND` | Raw Banner AR indicator for the current term; empty when there is no `SFBETRM` row |
| `AR_STATUS` | Readable form of `SFBETRM_AR_IND`: None / Accepted / Confirmed; any other code is shown as-is |
| `CREDIT_HR_SUM` | Current-term credit hours |
| `LAST_TERM` | Most recent term the student was VA-certified. Can be the current term or a later one |
| `LAST_BENEFIT` | Description of that certification's benefit chapter |
| `RCC_SUBMITTED` | `Yes` if an RCC response matched the student (on an exclusive or a shared address), otherwise `No` |
| `PAYMENT_PLAN_REQUESTED` | `Yes` or `No` from the matched response; empty when `RCC_SUBMITTED` is `No` |
| `FLAG` | `RCC MATCH ON SHARED EMAIL - VERIFY` when the only match was an address shared with another record; otherwise empty |

> **`AR_STATUS` reads backwards if you are new to Banner.** *Accepted* is the
> permanent, good state; *Confirmed* is only a temporary hold. The labels match
> what the Banner screens show, so they are kept as-is. Every row here is
> something other than Accepted.

## Assumptions specific to this environment

- **Term code arithmetic.** UNCG Banner term codes are `YYYYTT`. The query looks
  back up to two academic years (`CURRENT_TERM - 200`) for a student's last
  certification.
- **Email is the only join key.** Email is the only field the RCC form
  validates, so it is the only reliable way back to Banner.
- **Respondents are always @uncg.edu.** The form requires a UNCG Teams login.

## Audit notes

None recorded for this query. [`rcc-missing`](../rcc-missing/)'s audit notes
were checked on a closely related population; they are dated and may not hold
here.

## Known limitations

These describe the query as written; none has been fixed yet.

- RCC matching and the shared-address check read active addresses only
  (`GOREMAL_STATUS_IND = 'A'`). A response from an address that has since been
  deactivated is not matched. `rcc-missing` reads active and inactive rows for
  both.
- `&&CURRENT_TERM` is compared unquoted with text term columns. SQL Developer
  substitutes the bare number and Oracle converts implicitly, so it runs, but
  the comparison is numeric rather than text.
- Pasted addresses are lowercased (by the formula and the join) but not trimmed,
  so a stray space stops a match.
- A student who matched more than one response, with different payment plan
  answers, shows `Yes`: `MAX()` picks it as the tiebreak.
- There is no flag for a student with no active UNCG email; `EMAIL_ADDRESS` is
  simply empty.
- The respondent list is pasted by hand before each run; the query does not
  read the form system directly.
