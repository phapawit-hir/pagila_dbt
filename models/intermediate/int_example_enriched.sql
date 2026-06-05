-- Intermediate rules:
--   * ref() only — never source()
--   * Ephemeral (compiled inline into consumers, no DB object created)
--   * This is the layer for joins and light business logic

with stg as (
    select * from {{ ref('stg_example') }}
),

bucketed as (
    select
        example_id,
        example_name,
        amount,
        created_at,
        case
            when amount < 100   then 'low'
            when amount < 1000  then 'mid'
            else                     'high'
        end as amount_bucket
    from stg
)

select * from bucketed
