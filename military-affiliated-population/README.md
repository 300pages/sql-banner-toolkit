# military-affiliated-population

Queries about which students are military-affiliated (veterans, service
members and their dependents) and whether Banner records it consistently. Each
query has its own folder holding the `.sql` file and a README with what it
does, what it needs, its output columns, assumptions and known limitations.

| Query | What it finds |
| --- | --- |
| [`indicators-all`](indicators-all/) | Every military-affiliated student enrolled in a term, with every military indicator Banner holds |
| [`indicators-mismatch`](indicators-mismatch/) | Active students whose military flags from the admissions application disagree with Banner's other military indicators |
