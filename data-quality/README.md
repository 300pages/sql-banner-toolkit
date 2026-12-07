# data-quality

Checks for Banner records that need fixing. Each query has its own folder holding the `.sql` file and a README with what it does, what it needs, its output columns and known limitations.

| Query | What it finds |
| --- | --- |
| [`courses-no-recent-sections`](courses-no-recent-sections/) | Active catalog courses with no section in the last five years |
| [`sections-campus-mismatch`](sections-campus-mismatch/) | Future sections whose campus differs from their building's campus |
