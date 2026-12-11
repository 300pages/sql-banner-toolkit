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
reference version of them; each copied CTE says so in a comment, and the ones
that differ say how. The two queries differ on purpose: this one keeps
students already certified for the current term, and it reports RCC
respondents instead of excluding them.

## What it does

1. Builds the population: every student ever VA-certified (`SGRVETN`).
2. Keeps only students whose most recent certification is within the last two
   academic years (`CURRENT_TERM - 200`), or is for a later term already on
   file. Students already certified for the current term stay in.
3. Narrows to students registered with credit hours > 0 in the current term.
4. Keeps only students whose AR indicator for the current term is not `Y`
   (Accepted). A student with no `SFBETRM` row for the term is kept.
5. Picks an outreach email per student: their active UNCG email (`TEMA`),
   falling back to an active UNCG email listed as EMA only if no TEMA exists.
6. Matches a pasted list of RCC respondents (email and payment plan answer) to
   the students' TEMA/EMA addresses, active or inactive. Respondents are
   marked, not excluded: `RCC_SUBMITTED` says whether a match was found, and
   `PAYMENT_PLAN_REQUESTED` carries the answer.
7. Flags (`FLAG`) a match that came only from an address shared with another
   person's Banner record, and a student with no active UNCG email to send to.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SGRVETN`, `SFRSTCR`, `STVRSTS`, `GOREMAL`, `SFBETRM`,
  `STVVETC`, `SPRIDEN` and `SPBPERS`
- Excel 365 for the formula that builds the pasted rows (it uses `LET`,
  `FILTER` and `SEQUENCE`)

## Before you run it

1. **Set the term in `PARAMS`.** It is the first thing in the query, right
   after `WITH` (Banner `YYYYTT` format, e.g. `202608`). Nothing asks for it:
   the query runs whatever term the file holds.
2. **Build the respondent rows.** The comment above `RCC_RESPONDENTS` holds an
   Excel formula that builds one `SELECT 'email', 'Yes' FROM DUAL` row per
   response from the Responses sheet (email in column D, payment plan answer
   in column AA, reduced to Yes or No). It keeps every respondent with an
   email, keeps a blank payment-plan answer as NULL, ignores leading spaces in
   the answer, and doubles apostrophes so an address cannot break the script.
   With no responses yet it shows
   `NO RESPONSES YET - leave the sample rows in place`; in that case do not
   paste anything.
3. **Paste the spilled output** in place of the two sample rows. The last row
   must not end with `UNION ALL`.
4. **Run it.** Ctrl+Enter (Run Statement) gives a grid that can be exported
   to a spreadsheet; F5 (Run Script) gives text. The run notes and header
   comments sit inside the statement, so Ctrl+Enter works wherever the
   cursor is.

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
| `RCC_SUBMITTED` | `Yes` if any of the student's UNCG addresses (active or inactive) matched a respondent, exclusive or shared; otherwise `No`. The row is kept either way |
| `PAYMENT_PLAN_REQUESTED` | `Yes` / `No` from the form. Empty when there is no match, or when the respondent left the question blank. If matched answers disagree, **any No wins**, since this list is about who is at risk. On a row flagged `RCC MATCH ON SHARED EMAIL - VERIFY`, this answer is unverified too: it may be the other record owner's |
| `FLAG` | Same wording as `rcc-missing`. `RCC MATCH ON SHARED EMAIL - VERIFY`: the only match was an address shared with another record. `NO UNCG EMAIL - MANUAL CHECK`: no active @uncg.edu TEMA or EMA to send to. Both can appear, separated by `;` |

> **`AR_STATUS` reads backwards if you are new to Banner.** *Accepted* is the
> permanent, good state; *Confirmed* is only a temporary hold. The labels match
> what the Banner screens show, so they are kept as-is. Every row here is
> something other than Accepted.

## Assumptions specific to this environment

- **Term code arithmetic.** UNCG Banner term codes are `YYYYTT`. The query looks
  back up to two academic years (`CURRENT_TERM - 200`) for a student's last
  certification.
- **Email is the only join key.** Email is the only field the RCC form
  validates, so it is the only reliable way back to Banner. This is a known
  weak point.
- **Respondents are always @uncg.edu.** The form requires a UNCG Teams login,
  so the RCC matching step does not filter on domain.
- **Active status depends on the job.** Outreach addresses use active rows
  only (`GOREMAL_STATUS_IND = 'A'`), since a deactivated address is not a
  valid one to send to. RCC matching and the shared-address check use active
  and inactive rows: if a response came from a now-inactive address and it can
  only match one student, that student did the form. Including inactive rows
  in the shared-address check keeps an address that was reassigned between
  two students from looking exclusive to either.
- **Later-term certifications count as the last cert.** `LAST_CERT` is not
  bounded to earlier terms, so a student already certified for a later term
  (e.g. spring filed before fall) stays on the list. `LAST_TERM` shows that
  later term.
- **The payment-plan question is required on the form (2026-12).** The formula
  handles a blank answer anyway, in case that changes.
- **A student can only submit once.** More than one matched answer can only
  come from shared addresses, so any-No-wins is a safeguard rather than a
  common case.

## Audit notes

Dated, and true of this institution's Banner instance only.

- **Shared addresses (2026-12).** The same finding as `rcc-missing`'s: 146
  shared @uncg.edu addresses on active rows, 225 on active plus inactive rows,
  so reading inactive rows adds 79 addresses whose make-up has not been
  reviewed. Future terms may flag more rows `RCC MATCH ON SHARED EMAIL - VERIFY`.
- **Equivalence check, 2026-12-07, term 202601.** This version returned exactly
  the same rows as the version first published, with the same pasted
  respondent list: no differing rows in either direction. Both versions end in
  `SELECT DISTINCT`, so there are no duplicate rows for the check to miss.
  None of the behaviour changes (inactive-row matching, trimming,
  any-No-wins, the `NO UNCG EMAIL` flag) affected any student that term.

## Known limitations

- The respondent list is pasted by hand before each run; the query does not
  read the form system directly.
- It is slow on a full term: about five and a half minutes for 282 rows
  (2026-12-11, this instance), with the term in `PARAMS` or in `DEFINE`. The
  cause has not been pinned down.
- Any-No-wins relies on `'No'` sorting before `'Yes'`; the comment above
  `EXCLUSIVE_MATCHES` says so.
