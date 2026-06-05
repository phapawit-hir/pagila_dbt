# dbt-template — agent notes

Per-tenant dbt project template for the `pg-warehouse-sme` Postgres warehouse.
Forked once per SME. Tenant-agnostic by design.

## Stack context

- Warehouse: PostgreSQL 16 on Pi 5 at `pi5.lan:5432`, database `postgres`.
- Per-tenant schemas: `<tenant>_raw`, `<tenant>_staging`, `<tenant>_marts`,
  `<tenant>_seeds`, `<tenant>_snapshots`.
- Per-tenant users: `<tenant>_dbt` (R/W on the four non-raw + SELECT on raw),
  `<tenant>_reader` (SELECT on `<tenant>_marts`, used by Metabase).
- Airflow on Pi 4 calls `dbt run --target prod` via `BashOperator`. Project
  mounted at `/opt/dbt/<tenant>/`.

## Schema resolution — the decision

**We use dbt's default `generate_schema_name` behavior. No override.**

dbt's default: `final_schema = "{target.schema}_{+schema}"`.

In `profiles.yml` we set `target.schema` to the **tenant prefix**
(e.g. `acme`), and in `dbt_project.yml` we set `+schema:` to the layer
(`staging`, `marts`, `seeds`, `snapshots`). The default concatenation
produces exactly the schemas we want:

| target.schema | +schema  | result          |
|---------------|----------|-----------------|
| `acme`        | `staging`| `acme_staging`  |
| `acme`        | `marts`  | `acme_marts`    |
| `dbt_pha`     | `staging`| `dbt_pha_staging` (dev sandbox) |

Why not the previous-lab `generate_schema_name` override? That fix existed
because the lab's `target.schema` was already a layer name (e.g. `staging`),
so concat produced `staging_staging`. Here `target.schema` is the tenant
prefix, so the default behavior is correct.

Why not `generate_schema_name_for_env`? It drops `target.schema` in prod,
which would land models in literal `staging` / `marts` schemas — breaking
per-tenant isolation.

## Layer rules — hard

| Layer        | Materialization | May call          | Naming     | Purpose                                  |
|--------------|-----------------|-------------------|------------|------------------------------------------|
| staging      | view            | `source()` only   | `stg_*`    | 1:1 with source; rename/cast/filter only |
| intermediate | ephemeral       | `ref()` only      | `int_*`    | joins, light business logic              |
| marts        | table           | `ref()` only      | `dim_*`, `fct_*` | Kimball star schema                |

**Do:**
- One `stg_*` per source table.
- Push joins out of staging.
- Document `fct_*` grain in a top-of-file comment.
- Put cross-source business logic in `intermediate/`.
- Tag every model implicitly via `vars.tenant` (Airflow selects with
  `--select tag:<tenant>`).

**Don't:**
- Call `source()` outside `staging/` — ever.
- Call another tenant's models via `ref()` (forks are isolated).
- Materialize intermediate as anything other than ephemeral.
- Set `+schema:` to anything other than the layer name.
- Override `generate_schema_name` (see above).

## What a fork changes vs. what stays the same

**Changes per fork:**
- `dbt_project.yml` → `name`, `profile`, key under `models:`, `seeds:`,
  `snapshots:`, `vars.tenant`.
- `models/staging/_sources.yml` → `schema: <tenant>_raw` and the list of
  source tables.
- `models/staging/stg_*.sql` → real staging models (delete the example).
- `models/marts/*.sql` → real dims and facts.
- `models/intermediate/*.sql` → real business logic.
- `seeds/*.csv` → real lookup data.
- `snapshots/*.sql` → real SCD-2 sources.
- `~/.dbt/profiles.yml` top-level key → `<tenant>:`.

**Stays the same:**
- Folder layout (`staging/`, `intermediate/`, `marts/`, `seeds/`,
  `snapshots/`, `macros/`, `tests/`, `analyses/`).
- Materialization rules per layer.
- Naming conventions (`stg_`, `int_`, `dim_`, `fct_`).
- `packages.yml` and `requirements.txt` pins (bump deliberately, together).
- `.gitignore`.
- `macros/audit_columns.sql`.
- No `generate_schema_name` override.

## Files of note

- `macros/audit_columns.sql` — `{{ audit_columns() }}` adds `dbt_loaded_at`
  and `dbt_invocation_id` to any model. Use sparingly in marts.
- `tests/assert_example_positive.sql` — singular test pattern. Singular
  tests fail when they return rows.
- `analyses/example_adhoc.sql` — compile-only; `dbt compile` writes the
  rendered SQL to `target/compiled/` for paste-into-psql exploration.

## Sources

- dbt project structure: https://docs.getdbt.com/best-practices/how-we-structure/1-guide-overview
- Custom schemas (why we don't override): https://docs.getdbt.com/docs/build/custom-schemas
- dbt-core 1.9.10: https://pypi.org/project/dbt-core/1.9.10/
- dbt-postgres 1.9.1: https://pypi.org/project/dbt-postgres/1.9.1/
- dbt_utils 1.3.3: https://hub.getdbt.com/dbt-labs/dbt_utils/1.3.3/
- Prior lab macro carried-forward decision: /app/labs/test-elt-etl-lab-by-claude-agent/dbt/elt_lab/macros/generate_schema_name.sql (consulted, then dropped — see "Schema resolution" above)
- pg-warehouse-sme onboarding contract: /app/selfhosted-software/pg-warehouse-sme/README.md (per-tenant schema + user layout)
