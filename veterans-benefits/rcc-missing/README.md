# Certified, No-Form-Response Follow-Up Query (Banner / Oracle SQL)

Finds VA benefits students certified within the last two academic years
(including a later term already on file) who are registered for the current term but have not yet submitted a Request for Class Certification
(RCC). Used to send reminder emails without manually cross-referencing
rosters.

**File:** `rcc-missing.sql` (originally `prevcert-noform-followup.sql`)

## What it does

1. Builds the population: every student ever VA-certified (`SGRVETN`).
2. Keeps only students whose most recent certification is within the last two
   academic years (`CURRENT_TERM - 200`), or is for a later term.
3. Narrows to students registered with credit hours > 0 in the current term.
4. Excludes anyone already certified for the current term.
5. Picks an outreach email per student: their active official UNCG email
   (`TEMA`), falling back to an active UNCG email listed as EMA only if
   no TEMA exists.
6. Cross-references a pasted list of RCC respondent emails and excludes
   students whose response can be matched to them individually. Active and
   inactive addresses both count for matching, so a response from an address
   that has since been deactivated still marks the student as done.
7. Flags (`FLAG`) any match that came only from an email address shared with
   another person's Banner record, since that match can't be trusted to
   belong to the student being evaluated, and any student with no active
   UNCG email to send to.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Uses `SYS.ODCIVARCHAR2LIST` to inline a pasted list — Oracle-specific,
  no external table or temp table required. Each list takes at most 999
  values, which is why the paste comes in two parts.
- No special privileges beyond read access to the tables the query uses: `SGRVETN`, `SFRSTCR`, `STVRSTS`,
  `SFBETRM`, `STVVETC`, `GOREMAL`, `SPRIDEN` and `SPBPERS`.

## Before you run it

1. **Paste the RCC respondent list, in two parts.** One list takes at most 999
   values (1,000 or more fails with `ORA-00939: too many arguments for
   function`), so `RCC_RESPONDENTS` has two marked paste spots. Each takes a
   comma-separated, single-quoted list of email addresses in brackets (the
   query trims and lowercases them). If your respondent data lives in a
   spreadsheet, these Excel formulas build each part from a column of
   addresses, rows 1 to 999 and rows 1000 to 1998:

   ```
   ="('" & LOWER(TEXTJOIN("','", TRUE, Responses!D1:D999)) & "')"
   ="('" & LOWER(TEXTJOIN("','", TRUE, Responses!D1000:D1998)) & "')"
   ```

   With fewer than 999 rows, the second formula gives `('')`; paste it or
   leave the placeholder, since an empty value matches nobody. Together the
   two parts hold 1,998 rows, the header included.
2. **Run it with Ctrl+Enter (Run Statement).** The results come back in a
   grid that can be exported to a spreadsheet.
3. **Enter the term when asked.** The query uses a bind variable,
   `:CURRENT_TERM`, so SQL Developer asks for it once per run (Banner
   `YYYYTT` format, e.g. `202608`). The box is filled in with the last term
   used, so check it before clicking Apply. F5 (Run Script) stops with
   `SP2-0552: Bind variable "CURRENT_TERM" not declared` instead of
   running.

## Output columns

| Column | Meaning |
|---|---|
| `STUDENT_ID` | Banner ID |
| `EMAIL_ADDRESS` | Best available active UNCG outreach address (TEMA, or EMA if no TEMA) |
| `LEGAL_LAST_NAME` | Legal name, from `SPRIDEN` |
| `LEGAL_FIRST_NAME` | Legal name, from `SPRIDEN` |
| `PREFERRED_NAME` | Preferred first name, from `SPBPERS` — use this for the greeting line in outreach emails when present |
| `SFBETRM_AR_IND` | Raw Banner AR indicator for the current term |
| `AR_STATUS` | Readable form of `SFBETRM_AR_IND` — None / Accepted / Confirmed; any other code is shown as-is |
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
- **Later-term certifications count as the last cert.** `LAST_CERT` is not
  bounded to earlier terms, so a student already certified for a later term
  (e.g. spring filed before fall) but not the current one stays on the list,
  including a new student with no earlier certification. `LAST_TERM` shows
  that later term.

## Audit notes (this institution's data, each dated)

These were checked against real data before finalizing the query and may
not generalize to other Banner instances:

- **Duplicate active TEMA/EMA addresses per student: effectively zero (2026-08).**
  Early versions of this query included flags and fallback logic for
  students with multiple UNCG addresses of the same type. That logic was
  removed after confirming it wasn't needed here.
- **Missing active TEMA: some previously-certified students, none of the
  enrolled ones (2026-08).** Across everyone ever certified, some had no
  active TEMA. Among students enrolled that term (the population the query
  outputs), none lacked an active TEMA. The EMA fallback and the
  `NO UNCG EMAIL - MANUAL CHECK` flag stay as safety nets for other terms.
- **Shared addresses: mostly noise, with the inactive-row addition not yet
  characterized (2026-08, 2026-12).** Addresses attached to multiple Banner
  IDs were almost entirely old diagnostic/test student records or
  bad data entry person records; that was judged on active rows only. On
  2026-12 the count was 146 shared @uncg.edu addresses on active rows and 225
  on active plus inactive rows, so reading inactive rows adds 79 addresses
  whose make-up has not been reviewed. The effect is that a respondent whose
  old inactive address also sits on another record is kept and flagged
  instead of excluded. The shared-email `FLAG` exists as a narrow
  safety net for the rare case where it does matter, rather than a broad
  "this address is suspicious" warning.
- **Multiple `SGRVETN` rows for one student in one term: none (2026-12).** `SELECT DISTINCT` is therefore not hiding a duplicate benefit
  row; it is kept as a harmless safeguard.

## Known limitations

- Requires a manual copy-paste of the RCC respondent list before each run;
  it does not query the RCC/form system directly.
- Email is used as the sole matching key because it's the only field the
  RCC form validates.
