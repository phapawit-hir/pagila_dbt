-- SCD-2 snapshot of stg_example. Captures historical changes to (example_name, amount).
-- Schedule `dbt snapshot` separately from `dbt run` in Airflow.
--
-- Lands in <tenant>_snapshots.snap_example (via +schema: snapshots in dbt_project.yml).

{% snapshot snap_example %}

    {{
        config(
          target_schema=generate_schema_name('snapshots'),
          unique_key='example_id',
          strategy='check',
          check_cols=['example_name', 'amount'],
          invalidate_hard_deletes=True,
        )
    }}

    select * from {{ ref('stg_example') }}

{% endsnapshot %}
