{#
  Adds standard audit columns to any select.
  Usage:
    select
      col_a,
      col_b,
      {{ audit_columns() }}
    from ...
#}
{% macro audit_columns() %}
    current_timestamp                  as dbt_loaded_at,
    '{{ invocation_id }}'              as dbt_invocation_id,
    '{{ this.identifier }}'            as dbt_model_name
{% endmacro %}
