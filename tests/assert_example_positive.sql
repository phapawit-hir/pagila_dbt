-- Singular test: FAILS when this query returns rows.
-- Pattern: write a SELECT that surfaces the bad rows.
--
-- Run with: dbt test --select assert_example_positive

select
    example_id,
    amount
from {{ ref('fct_example') }}
where amount <= 0
