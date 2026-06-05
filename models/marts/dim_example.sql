-- Mart rules:
--   * ref() only
--   * Materialized as a table (set in dbt_project.yml)
--   * Kimball naming: dim_ for dimensions, fct_ for facts

with src as (
    select * from {{ ref('stg_example') }}
)

select
    example_id,
    example_name,
    {{ audit_columns() }}
from src
