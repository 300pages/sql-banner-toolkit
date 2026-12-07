# Banner ID from a Phone Number (Banner / Oracle SQL)

Finds the Banner ID of whoever has a given phone number on record.

**File:** `id-from-phone.sql` (originally `reversephonelookup.sql`)

## What it does

Searches every phone number in `SPRTELE` for an exact match and returns the
Banner ID of each person who has it.

## Requirements

- Oracle SQL (tested in SQL Developer against a Banner/Ellucian ERP instance)
- Read access to `SPRTELE` and `SPRIDEN`

## Before you run it

1. **Enter the number.** Replace the placeholder `'0000000'` with the
   seven-digit number, digits only and **without the area code**, which Banner
   stores in a separate column.

## Output columns

| Column | Meaning |
|---|---|
| `SPRIDEN_ID` | Banner ID of each person with that number |

## Audit notes

None recorded for this query.

## Known limitations

These describe the query as written; none has been fixed yet.

- The area code is not checked, so the same seven digits in another area code
  also match.
- Every phone row counts, including old and inactive numbers of any type.
- The number has to match exactly as stored.
