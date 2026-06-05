# dbt-template

A clean starting template for a per-tenant dbt project against the
`pg-warehouse-sme` Postgres instance. **Fork this repo once per SME.**

- Source data lives in `<tenant>_raw` (loaded by Airflow EL).
- This project transforms `<tenant>_raw` → `<tenant>_staging` → `<tenant>_marts`.
- Metabase reads `<tenant>_marts` via `<tenant>_reader`.

## Onboard a new SME — end-to-end

You want to onboard `mybiz`. Run, in order:

### 1. Provision tenant on the warehouse

On the Pi 5 hosting `pg-warehouse-sme`:

```bash
cd /app/selfhosted-software/pg-warehouse-sme
make onboard-tenant TENANT=mybiz
```

This creates `mybiz_raw`, `mybiz_staging`, `mybiz_marts`, `mybiz_seeds`,
`mybiz_snapshots` schemas and the `mybiz_dbt` (R/W on those four) and
`mybiz_reader` (SELECT on `mybiz_marts`) Postgres users. Save their passwords.

### 2. Fork this template

```bash
cd /app/dbt
git clone <this-template-repo-url> mybiz
cd mybiz
```

### 3. Rename the project

Two strings to replace — `tenant_template` → `mybiz` — in:

- `dbt_project.yml` → `name:`, `profile:`, the key under `models:`, `seeds:`,
  `snapshots:`, and `vars.tenant:`.
- `models/staging/_sources.yml` → `schema: mybiz_raw`.

One-liner if you trust it:

```bash
grep -rl 'tenant_template' --include='*.yml' --include='*.sql' . | xargs sed -i 's/tenant_template/mybiz/g'
sed -i 's/<TENANT>_raw/mybiz_raw/g' models/staging/_sources.yml
```

### 4. Install dbt + dependencies

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
dbt deps
```

### 5. Configure your profile

Copy the template and set env vars:

```bash
mkdir -p ~/.dbt
cp profiles.yml.example ~/.dbt/profiles.yml
# The profile key in profiles.yml must match `profile:` in dbt_project.yml.
# After step 3 above, edit ~/.dbt/profiles.yml and rename the top-level key
# `tenant_template:` → `mybiz:`.

export DBT_HOST=pi5.lan
export DBT_DEV_USER=mybiz_dbt
export DBT_DEV_PASSWORD='...'         # from step 1
export DBT_DEV_SCHEMA=dbt_yourname    # personal sandbox prefix
```

### 6. Smoke-test

```bash
dbt debug          # checks connection
dbt seed
dbt run
dbt test
```

Models will land in `dbt_yourname_staging`, `dbt_yourname_marts`, etc.

### 7. Replace the example models

The `models/staging/stg_example.sql`, `models/marts/dim_example.sql`,
`fct_example.sql`, the `int_example.sql`, the example seed, and the snapshot
are **placeholders**. Replace them with models for your real source tables.
See `CLAUDE.md` for layer rules.

### 8. Wire into Airflow (production)

Place the fork at `/app/dbt/mybiz/` on Pi 4 (mounted as `/opt/dbt/mybiz/` in
the Airflow worker container). Use a `BashOperator`:

```python
BashOperator(
    task_id='dbt_run_mybiz',
    bash_command=(
        'cd /opt/dbt/mybiz && '
        'dbt run --target prod --profiles-dir /opt/dbt/mybiz '
        '--select tag:mybiz'
    ),
    env={
        'DBT_HOST': 'pi5.lan',
        'TENANT_DBT_USER': 'mybiz_dbt',
        'TENANT_DBT_PASSWORD': '{{ var.value.mybiz_dbt_password }}',
        'TENANT_SCHEMA_PREFIX': 'mybiz',
    },
)
```

Keep `profiles.yml` next to the project (`--profiles-dir`) so each tenant has
its own — never share one `~/.dbt/profiles.yml` across tenants in production.

## Day-2

- `dbt run --select state:modified+` — run modified models and their children.
- `dbt test --select <model>` — re-run tests for one model.
- `dbt docs generate && dbt docs serve` — browsable lineage + docs.
- `dbt snapshot` — refresh SCD-2 snapshots (schedule separately in Airflow).

## What stays the same across all SME forks

Folder layout, naming conventions (`stg_`, `int_`, `dim_`, `fct_`), layer
materialization rules, the seeds schema, the `dbt_utils` package pin, and
this README. Anything else — sources, models, tests — is tenant-specific.

See `CLAUDE.md` for the hard rules.
