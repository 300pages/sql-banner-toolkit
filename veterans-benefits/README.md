# veterans-benefits

Queries for VA education benefits certification and outreach. Each query has
its own folder holding the `.sql` file and a README with what it does, what it
needs, its output columns, assumptions and dated audit notes.

| Query | What it finds |
| --- | --- |
| [`rcc-missing`](rcc-missing/) | Students certified within the last two academic years, registered this term and not yet certified for it, who have not submitted an RCC |
| [`deferment-ar-status`](deferment-ar-status/) | Recently certified students registered this term who are not yet cleared by Accounts Receivable, with their RCC and payment plan status |
