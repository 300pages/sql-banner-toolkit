# Military-Affiliated Students With Indicators (Banner / Oracle SQL)

Lists every student enrolled in the chosen term who shows any sign of military
affiliation, marked as veteran, dependent or unclear, with every military
indicator Banner holds for them.

**File:** `indicators-all.sql` (originally `fulllistwithindicators.sql`)

## What it does

1. **Veteran.** Marks a student `VETERAN` if any of these say so:
   - the "in the armed forces" flag on the local military information table
     `GWBMILT` is `Y`
   - `SPBPERS`: veteran category `B` or `O`, a VA file number, or an active
     duty separation date
   - a military transcript source on their transfer record (`SHRTRIT`
     institutions coded `M-%`, or code `1175`)
   - a `GWBMILT` benefit code of `C1606`, `C1607`, `CHP30`, `CHP31`, `CHP32`,
     `CHP34` or `TA`
   - a VA certification (`SGRVETN`) under code `D`, `N`, `P`, `S`, `U` or `V`
2. **Dependent.** Marks a student `DEPENDENT` if any of these say so:
   - the `GWBMILT` "dependent or spouse of a service member" flag is `Y`
   - a `GWBMILT` benefit code of `CH35` or `MYCAA`
   - a VA certification under code `C` or `T`
   - a relationship to the service member on `GWBMILT`

   A student can be both, and then both columns are filled.
3. **Unclear.** Marks a student with a `GWBMILT` row who is neither of the above
   `UNCLEAR` if any of the vaguer `GWBMILT` fields is filled: intends to use VA
   benefits, benefit code `CH33` or `NS`, or any of the service fields (status,
   branch, pay grade, duties, home of record, state of legal residence,
   discharge, deployment dates).
4. Keeps those enrolled in the term (more than zero hours in `SFRSTCR` rows
   whose status counts toward enrollment in `STVRSTS`).
5. Adds every indicator: the `SPBPERS` veteran fields, the `GWBMILT` fields, the
   VA benefit chapters they have ever been certified under, and their military
   transcript sources.

The comment lines at the top of the file are research notes on indicators not
used yet (tuition assistance payment codes, NCTAP, DD214, nursing VAP).

## Requirements

- Oracle SQL 19c or later (it uses `LISTAGG(DISTINCT ...)`), tested in SQL
  Developer against a Banner/Ellucian ERP instance
- Read access to `SPRIDEN`, `SPBPERS`, `GWBMILT`, `SGRVETN`, `STVVETC`,
  `SHRTRIT`, `SFRSTCR` and `STVRSTS`

## Before you run it

1. **Set the term.** Change `DEFINE CURRENT_TERM = '202601'` at the top. It sets
   the value silently; it does not prompt.
2. **Run the whole script with F5 (Run Script),** so the `DEFINE` runs first.

## Output columns

| Column | Meaning |
| --- | --- |
| `SPRIDEN_ID` | Banner ID |
| `LAST_NAME` | Legal last name |
| `FIRST_NAME` | Legal first name |
| `VETERAN_STATUS` | `VETERAN` or empty |
| `DEPENDENT_STATUS` | `DEPENDENT` or empty |
| `UNCLEAR_STATUS` | `UNCLEAR` or empty; only filled when the other two are empty |
| `SPBPERS_VERA_IND` | Banner veteran category indicator |
| `SPBPERS_VETC_FILE_NUMBER` | VA file number |
| `SPBPERS_ACTIVE_DUTY_SEPR_DATE` | Active duty separation date |
| `GWBMILT_IN_ARMED_FORCES` | `GWBMILT` field, as stored |
| `GWBMILT_DEPD_SPOUSE_SM_IND` | `GWBMILT` dependent or spouse of a service member indicator |
| `GWBMILT_RELATIONSHIP_OF_SM` | `GWBMILT` relationship to the service member |
| `GWBMILT_MILT_VET_ED_BENF_IND` | `GWBMILT` intends to use VA education benefits (from the admissions application) |
| `GWBMILT_MVBN_CODE` | `GWBMILT` field, as stored |
| `GWBMILT_MLST_CODE` | `GWBMILT` field, as stored |
| `GWBMILT_MLBR_CODE` | `GWBMILT` field, as stored |
| `GWBMILT_PYGD_CODE` | `GWBMILT` field, as stored |
| `GWBMILT_CL_PERM_DTYS_CODE` | `GWBMILT` field, as stored |
| `GWBMILT_HOME_OF_RECORD` | `GWBMILT` field, as stored |
| `GWBMILT_STAT_LEGLRES_CODE` | `GWBMILT` field, as stored |
| `GWBMILT_DISCHRG_DTYS_CODE` | `GWBMILT` field, as stored |
| `GWBMILT_DEPLOY_BEGIN_DATE` | `GWBMILT` deployment begin date |
| `GWBMILT_DEPLOY_END_DATE` | `GWBMILT` deployment end date |
| `BENEFITS_USED` | VA benefit chapters ever certified, comma-separated |
| `MIL_SBGI_CODES` | Military transcript source codes, comma-separated |

Sorted by last name, then first name.

The output includes the VA file number, which can be a Social Security number.
Treat it as confidential and keep it at work.

## Assumptions specific to this environment

- **`GWBMILT` is a local table** (the `GW` prefix), filled from the admissions
  application. Another Banner school will have its own source or none.
- The benefit codes, VA certification codes and military transcript source
  codes (`M-%` and `1175`) are this instance's, as is which of them count as
  veteran, dependent or vague.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- `&&CURRENT_TERM` is not quoted, so the term is compared as a number with the
  text column `SFRSTCR_TERM_CODE`.
- A student enrolled only in zero-credit courses is left out.
- A transcript source that appears on more than one transfer record is listed
  more than once in `MIL_SBGI_CODES`.
- The veteran, dependent and unclear groups are built from every person in
  `SPRIDEN`, not only enrolled students. That does not change the result.
- The veteran, dependent and unclear lists are repeated in
  `indicators-mismatch`, in this folder; a change to one has to be made in
  both.
- Its `SHRTRIT_MIL` and `SGRVETN_MIL` CTEs are copies of the ones in
  `student-lookups/military-indicators`; a change to one has to be made in both.
