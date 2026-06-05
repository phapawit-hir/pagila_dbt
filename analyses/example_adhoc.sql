-- Analyses are NOT run by `dbt run`. They are compiled by `dbt compile`
-- to target/compiled/<project>/analyses/<file>.sql so you can paste the
-- rendered SQL into psql for ad-hoc exploration.

select
    amount_bucket,
    count(*)        as event_count,
    sum(amount)     as total_amount,
    avg(amount)     as avg_amount
from {{ ref('fct_example') }}
group by 1
order by 1
