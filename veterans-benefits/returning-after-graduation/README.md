# Returning After Graduation (Banner / Oracle SQL)

For a list of graduating students, shows which of them have applied for the
next term, so it is easy to tell who is coming back and whose student file
should stay in the active folder.

**File:** `returning-after-graduation.sql` (originally
`graduatingmighthaveapp.sql`)

## What it does

1. Finds each student's latest application entry term (`SARADAP`).
2. Keeps students from the pasted list whose latest application is for the
   chosen term.
3. Returns the application's level, so a graduate application stands out from
   an undergraduate one.

A student from the list who is **not** in the output has no application whose
latest entry term is the chosen term.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SPRIDEN` and `SARADAP`

## Before you run it

1. **Set the term.** It is hardcoded as `'202608'` in
   `SARADAP_TERM_CODE_ENTRY = '202608'`.
2. **Paste the student IDs.** Replace the placeholder in
   `SPRIDEN_ID IN ('000000000')` with the graduating students' Banner IDs,
   quoted and comma-separated.

## Output columns

| Column | Meaning |
|---|---|
| `SPRIDEN_ID` | Banner ID |
| `SARADAP_LEVL_CODE` | Level of the application |
| `MAX_TERM` | Latest application entry term; always the chosen term, after the filter |

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- The term is hardcoded rather than set with `DEFINE`.
- A student whose latest application is for a **later** term than the chosen
  one is left out, although they are also coming back.
- Any application counts, whatever its decision: applied is not the same as
  admitted.
- `MAX_TERM` carries no information after the filter.
- A student with applications at two levels for the term appears once per level.
