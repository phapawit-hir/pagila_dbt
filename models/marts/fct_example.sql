-- Grain: one row per example event (example_id, created_at).
-- Mart rules:
--   * ref() only
--   * Materialized as a table

with enriched as (
    select * from {{ ref('int_example_enriched') }}
)

select
    example_id,
    amount,
    amount_bucket,
    created_at,
    {{ audit_columns() }}
from enriched
