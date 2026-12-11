# Military Indicators for Specific Students (Banner / Oracle SQL)

Shows every military-affiliation signal Banner holds for the students you name,
to see why each is, or is not, counted as military-affiliated: Banner's veteran fields,
the local military information record, VA benefits used and military
transcript sources.

**File:** `military-indicators.sql` (originally
`STUDENTSPECIFICmilitaryindicators.sql`)

## What it does

For each student, one row with:

- Banner's veteran fields from `SPBPERS`
- the fields of the local military information table `GWBMILT`
- every VA benefit chapter they have been certified under (`SGRVETN`), as one
  list
- every military transcript source on their transfer record (`SHRTRIT`
  institutions coded `M-%`, plus code `1175`), as one list

## Requirements

- Oracle SQL 19c or later (it uses `LISTAGG(DISTINCT ...)`), tested in SQL
  Developer against a Banner/Ellucian ERP instance
- Read access to `SPRIDEN`, `SPBPERS`, `GWBMILT`, `SGRVETN`, `STVVETC` and
  `SHRTRIT`
- `GWBMILT` is a local table (the `GW` prefix); another Banner school will have
  its own source or none. Its benefits indicator comes from the admissions
  application.
- The military transcript source codes (`M-%` and `1175`) are this instance's.

## Before you run it

1. **Enter the students.** In the `PERSON` CTE, replace the placeholders in
   `SPRIDEN_ID IN ('000000000','000000001')` with one Banner ID or several,
   quoted and comma-separated.
2. **Run it.** Ctrl+Enter (Run Statement) gives a grid that can be exported
   to a spreadsheet; F5 (Run Script) gives text.

## Output columns

| Column | Meaning |
|---|---|
| `SPRIDEN_ID` | Banner ID |
| `SPRIDEN_LAST_NAME` | Legal last name |
| `SPRIDEN_FIRST_NAME` | Legal first name |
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

The output includes the VA file number, which can be a Social Security number.
Treat it as confidential and keep it at work.

## Audit notes

None recorded for this query.

## Known limitations

- It has no `ORDER BY`, so several students come back in no
  particular order.
- Its `SHRTRIT_MIL` and `SGRVETN_MIL` CTEs are copies of the ones in
  `military-affiliated-population/indicators-all`; a change to one has to be
  made in both.
- A transcript source that appears on more than one transfer record is listed
  more than once in `MIL_SBGI_CODES`.
- The file starts with two blank lines.
