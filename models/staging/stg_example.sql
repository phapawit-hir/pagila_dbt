-- Staging rules:
--   * 1:1 with source.raw.example
--   * Only rename / cast / trim / filter — NO joins, NO business logic
--   * source() is allowed ONLY in staging models
--   * Materialized as a view (set in dbt_project.yml)

with source as (
    select * from {{ source('raw', 'example') }}
),

renamed as (
    select
        id                              as example_id,
        nullif(trim(name), '')          as example_name,
        cast(amount as numeric(18, 2))  as amount,
        cast(created_at as timestamptz) as created_at
    from source
    where id is not null
)

select * from renamed
