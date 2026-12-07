# Military Indicator Mismatches (Banner / Oracle SQL)

Lists students who have been active since Spring 2025 and whose military
information record (from the admissions application) disagrees with Banner's
other military indicators, and says whether each needs a veteran update, a
dependent update or a review.

**File:** `indicators-mismatch.sql` (originally
`GWAMILTallmilitaryindicatorcomparisonnew.sql`)

## What it does

It compares the two flags on the local military information table `GWBMILT`,
"in the armed forces" and "dependent or spouse of a service member", against
every other military sign Banner holds.

1. **Veteran.** A student whose armed-forces flag is `Y` is `POPULATED`. A
   student without it is `MISSING` if any of these say veteran:
   - `SPBPERS`: veteran category `B` or `O`, a VA file number, or an active
     duty separation date
   - a military transcript source on their transfer record (`SHRTRIT`
     institutions coded `M-%`, or code `1175`)
   - a `GWBMILT` benefit code of `C1606`, `C1607`, `CHP30`, `CHP31`, `CHP32`,
     `CHP34` or `TA`
   - a VA certification (`SGRVETN`) under code `D`, `N`, `P`, `S`, `U` or `V`
2. **Dependent.** A student whose dependent flag is `Y` is `POPULATED`. A
   student without it is `MISSING` if any of these say dependent:
   - a `GWBMILT` benefit code of `CH35` or `MYCAA`
   - a VA certification under code `C` or `T`
   - a relationship to the service member on `GWBMILT`
3. **Unclear.** A student with a `GWBMILT` row who is in neither group above,
   with neither flag set, is `UNCLEAR` if any of the vaguer `GWBMILT` fields is
   filled: intends to use VA benefits, benefit code `CH33` or `NS`, or any of
   the service fields (status, branch, pay grade, duties, home of record, state
   of legal residence, discharge, deployment dates).
4. Keeps students with an active student record (`SGBSTDN` status `AS`)
   effective `202501` or later who show any military sign at all.
5. Returns only those with something `MISSING` or `UNCLEAR`, with a status
   saying what to do.

A student with both flags already set has nothing to fix and is not listed.

| `GWBMILT_STATUS_CHECK` | Veteran | Dependent | Meaning |
| --- | --- | --- | --- |
| `NEEDS VETERAN UPDATE` | `MISSING` | empty | Veteran signs, no flag |
| `NEEDS DEPENDANT UPDATE` | empty | `MISSING` | Dependent signs, no flag |
| `NEEDS REVIEW DEP WITH VET INDIC` | `MISSING` | `POPULATED` | Flagged dependent, but has veteran signs |
| `NEEDS REVIEW VET WITH DEP INDIC` | `POPULATED` | `MISSING` | Flagged veteran, but has dependent signs |
| `NEEDS REVIEW NONE WITH BOTH INDIC` | `MISSING` | `MISSING` | Neither flag, signs of both |
| `NEEDS REVIEW NONE WITH VAGUE INDIC` | empty | empty | Neither flag, only vague signs (`GWBMILT_UNCLEAR` is set) |

The lines commented out at the end turn the result into a count of students
per status: uncomment `--, STATUS AS(`, the `--)` after the `ORDER BY`, and the
`SELECT` below it.

The comment lines at the top of the file are research notes on indicators not
used yet (tuition assistance payment codes, NCTAP, DD214, nursing VAP).

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SPRIDEN`, `SGBSTDN`, `SPBPERS`, `GWBMILT`, `SGRVETN` and
  `SHRTRIT`

## Before you run it

Nothing to set. The start term `202501` is hardcoded in
`SGBSTDN_TERM_CODE_EFF>='202501'`; change it to move the window.

## Output columns

| Column | Meaning |
| --- | --- |
| `SPRIDEN_ID` | Banner ID |
| `SPRIDEN_LAST_NAME` | Legal last name |
| `SPRIDEN_FIRST_NAME` | Legal first name |
| `GWBMILT_VETERAN` | `POPULATED`, `MISSING` or empty, as above |
| `GWBMILT_DEPENDANT` | `POPULATED`, `MISSING` or empty, as above |
| `GWBMILT_UNCLEAR` | `UNCLEAR` or empty |
| `GWBMILT_STATUS_CHECK` | What needs doing, from the table above |

Sorted by last name, then first name.

## Assumptions specific to this environment

- **`GWBMILT` is a local table** (the `GW` prefix), filled from the admissions
  application. Another Banner school will have its own source or none.
- The benefit codes, VA certification codes and military transcript source
  codes (`M-%` and `1175`) are this instance's, as is which of them count as
  veteran, dependent or vague.
- `AS` is the active student status.

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- The status uses `CASE WHEN`. Each branch tests two columns, so it is not a
  `DECODE` case.
- "Active since Spring 2025" means any `AS` student record effective `202501` or
  later, so a student who has since become inactive is still included. The
  start term is hardcoded.
- Every table in the main query is `FULL OUTER JOIN`ed and then filtered in the
  `WHERE`, so the joins act as inner or left joins, and rows multiply (one per
  student record, certification and transfer record) before `DISTINCT` removes
  them.
- The veteran, dependent and unclear groups are built from every person in
  `SPRIDEN`, not only active students. That does not change the result.
- The `ORDER BY` inside `RESULTS` has no effect.
- The veteran, dependent and unclear lists are repeated in `indicators-all`, in
  this folder; a change to one has to be made in both.
- "Dependant" is spelled that way in the column names and statuses.
