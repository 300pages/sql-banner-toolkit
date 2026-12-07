# veterans-benefits

Queries for VA education benefits certification and outreach. Each query has
its own folder holding the `.sql` file and a README with what it does, what it
needs, its output columns, assumptions and dated audit notes.

| Query | What it finds |
| --- | --- |
| [`rcc-missing`](rcc-missing/) | Students certified within the last two academic years, registered this term and not yet certified for it, who have not submitted an RCC |
| [`deferment-ar-status`](deferment-ar-status/) | Recently certified students registered this term who are not yet cleared by Accounts Receivable, with their RCC and payment plan status |
| [`rcc-pending-part-of-term`](rcc-pending-part-of-term/) | RCC respondents not yet certified for the term, with hours by part of term and level, to spot part-of-term problems worth reaching out about |
| [`benefits-intended-never-certified`](benefits-intended-never-certified/) | Students who said on their application they plan to use VA education benefits but have never been certified, registered now or admitted for a later term |
| [`grad-full-time-exception`](grad-full-time-exception/) | VA benefit users with the graduate full-time exception cohort (counted as full time regardless of hours) |
| [`no-registration-after-cert`](no-registration-after-cert/) | Students certified for a term who now have no enrolled hours |
| [`residency-out-of-state`](residency-out-of-state/) | Certified, registered students whose residency is not in-state, to check no Choice Act or Yellow Ribbon review was missed |
| [`changes-after-cert`](changes-after-cert/) | Every registration change in a term by certified students, with the certification date, to review changes made after certification |
| [`changes-backdated`](changes-backdated/) | Backdated registration changes made after certification, in every term since 2019 |
| [`audit-student-schedules`](audit-student-schedules/) | Full registered schedules across all terms for the sample list of students in a VA audit |
| [`returning-after-graduation`](returning-after-graduation/) | For a list of graduating students, who has applied for the next term, so their files can stay in the active folder |
