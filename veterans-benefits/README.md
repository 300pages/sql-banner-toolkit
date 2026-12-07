# Previously-Certified, No-Form-Response Follow-Up Query (Banner / Oracle SQL)

Finds previously-certified VA benefits students who are registered for the
current term but have not yet submitted a Request for Class Certification
(RCC). Used to send reminder emails without manually cross-referencing
rosters.

**File:** `prevcert-noform-followup.sql`

## What it does

1. Builds the population: every student ever VA-certified (`SGRVETN`).
2. Narrows to students registered with credit hours > 0 in the current term.
3. Excludes anyone already certified for the current term.
4. Picks an outreach email per student: their active official UNCG email
   (`TEMA`), falling back to an active UNCG email listed as EMA only if
   no TEMA exists.
5. Cross-references a pasted list of RCC respondent emails and excludes
   students whose response can be matched to them individually. Active and
   inactive addresses both count for matching, so a response from an address
   that has since been deactivated still marks the student as done.
6. Flags (`FLAG`) any match that came only from an email address shared with
   another person's Banner record, since that match can't be trusted to
   belong to the student being evaluated, and any student with no active
   UNCG email to send to.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Uses `SYS.ODCIVARCHAR2LIST` to inline a pasted list — Oracle-specific,
  no external table or temp table required.
- No special privileges beyond read access to the tables listed below.

## Before you run it

1. **Set the term.** Edit the `DEFINE CURRENT_TERM` line near the top
   (Banner `YYYYTT` format, e.g. `202608`).
2. **Paste the RCC respondent list.** Replace the placeholder values inside
   `RCC_RESPONDENTS` with a lowercase, comma-separated, single-quoted list
   of email addresses. If your respondent data lives in a spreadsheet, this
   Excel formula builds the paste-ready string from a column of addresses:

   ```
   ="('" & LOWER(TEXTJOIN("','", TRUE, Responses!D:D)) & "')"
   ```
3. **Run the whole script with F5 (Run Script), not Ctrl+Enter.** `DEFINE`
   only takes effect when the script is run as a script. Running the
   statement alone reuses the last defined value or prompts for one.

## Output columns

| Column | Meaning |
|---|---|
| `STUDENT_ID` | Banner ID |
| `EMAIL_ADDRESS` | Best available active UNCG outreach address (TEMA, or EMA if no TEMA) |
| `LEGAL_LAST_NAME` | Legal name, from `SPRIDEN` |
| `LEGAL_FIRST_NAME` | Legal name, from `SPRIDEN` |
| `PREFERRED_NAME` | Preferred first name, from `SPBPERS` — use this for the greeting line in outreach emails when present |
| `SFBETRM_AR_IND` | Raw Banner AR indicator for the current term |
| `AR_STATUS` | Readable form of `SFBETRM_AR_IND` — None / Accepted / Confirmed |
| `CREDIT_HR_SUM` | Current-term credit hours |
| `LAST_TERM` | Most recent term the student was VA-certified. Can be a later term than the current one if a certification is already on file for it |
| `LAST_BENEFIT` | Description of that certification's benefit chapter |
| `FLAG` | Blank unless something needs a human look. `RCC MATCH ON SHARED EMAIL - VERIFY` means the only RCC match was an address shared with another record, so check before treating as "no response". `NO UNCG EMAIL - MANUAL CHECK` means there is no active @uncg.edu TEMA or EMA to send to. Both can appear together, separated by `;` |

> **`AR_STATUS` reads backwards if you are new to Banner.** *Accepted* is the
> permanent, good state; *Confirmed* is only a temporary hold. The labels match
> what the Banner screens show, so they are kept as-is rather than renamed to
> something more intuitive.

## Assumptions specific to this environment

- **Term code arithmetic.** UNCG Banner term codes are `YYYYTT`. The query looks
  back up to two academic years (`CURRENT_TERM - 200`) for a student's last
  certification.
- **Email reliability.** Email is the only field the RCC submission form
  validates, so it's the only reliable join key back to Banner. This is a
  known weak point, see Audit Notes below.
- **Respondents are always @uncg.edu.** The form requires a UNCG Teams
  login, so the RCC matching step does not filter on domain.
- **Active status depends on the job.** Outreach addresses use active rows
  only (`GOREMAL_STATUS_IND = 'A'`), since a deactivated address is not a
  valid one to send to. RCC matching and the shared-address check use active
  and inactive rows: if a response came from a now-inactive address and it can
  only match one student, that student did the form. Including inactive rows
  in the shared-address check keeps an address that was reassigned between
  two students from looking exclusive to either.
- **Future certifications count as the last cert.** A student already
  certified for a later term but not the current one stays on the list;
  `LAST_TERM` shows that later term.

## Audit notes (as of 2026-08, this institution's data)

These were checked against real data before finalizing the query and may
not generalize to other Banner instances:

- **Duplicate active TEMA/EMA addresses per student: effectively zero.**
  Early versions of this query included flags and fallback logic for
  students with multiple UNCG addresses of the same type. That logic was
  removed after confirming it wasn't needed here.
- **Missing active TEMA: some previously-certified students, none of the
  enrolled ones.** Across everyone ever certified, a few hundred had no
  active TEMA. Among students enrolled that term (the population the query
  outputs), none lacked an active TEMA. The EMA fallback and the
  `NO UNCG EMAIL - MANUAL CHECK` flag stay as safety nets for other terms.
- **Shared addresses: mostly noise.** Addresses attached to multiple Banner
  IDs were almost entirely old diagnostic/test student records or
  bad data entry person records. This was measured on active rows only; the
  shared-address check now also reads inactive rows, which has not been
  audited separately. The shared-email `FLAG` exists as a narrow, low-noise
  safety net for the rare case where it does matter, rather than a broad
  "this address is suspicious" warning.
- **Multiple `SGRVETN` rows for one student in one term: none (re-checked
  2026-12).** `SELECT DISTINCT` is therefore not hiding a duplicate benefit
  row; it is kept as a harmless safeguard.

## Known limitations

- Requires a manual copy-paste of the RCC respondent list before each run;
  it does not query the RCC/form system directly.
- Email is used as the sole matching key because it's the only field the
  RCC form validates.
