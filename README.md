# Meridian

**Production-grade e-commerce data platform — from ingestion to insight.**

[![CI](https://github.com/bigturtle679/Meridian/actions/workflows/ci.yml/badge.svg)](https://github.com/bigturtle679/Meridian/actions)
![Python](https://img.shields.io/badge/Python-3.12-blue?logo=python&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-336791?logo=postgresql&logoColor=white)
![Next.js](https://img.shields.io/badge/Next.js-16-black?logo=next.js)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![Airflow](https://img.shields.io/badge/Airflow-2.9-017CEE?logo=apacheairflow&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-Monitoring-E6522C?logo=prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana-Dashboard-F46800?logo=grafana&logoColor=white)

Multi-source data platform that ingests Brazilian e-commerce data (1.5M+ rows), enriches it with real-world geographic (ViaCEP) and financial (FX exchange rate) APIs, and serves analytics through a star schema warehouse with full monitoring.

---

## Why This Project

- **Multi-source ingestion** — batch CSV (9 files, dtype-enforced) + real-world API enrichment
- **Real-world enrichment** — ViaCEP geographic data (1000 CEPs) + BRL→USD/EUR exchange rates
- **Incremental processing** — MD5 checksum tracking, API sync state, dbt incremental models
- **Star schema warehouse** — 5 dimensions + 2 fact tables with SCD2-ready schema + FX columns
- **Monitoring** — Prometheus metrics, Grafana dashboard, pipeline observability
- **API security** — X-API-Key authentication middleware (configurable)
- **Data quality** — dbt-expectations (range checks, row counts), referential integrity, source freshness
- **Full-stack dashboard** — Next.js + FastAPI with 60s polling, dark mode, 4 monitoring views
- **Production practices** — Docker Compose, CI/CD, pre-commit hooks, typed Python + TypeScript

---

## Architecture

```mermaid
graph LR
  subgraph Sources
    CSV["Olist CSVs (9 files)"]
    VCEP["ViaCEP API (geographic)"]
    FX["ExchangeRate API (financial)"]
  end

  subgraph Ingestion
    BC["Batch Loader<br/>dtype-enforced, MD5 checksum"]
    EC["Enrichment Client<br/>rate-limited, retry, cache"]
  end

  subgraph PostgreSQL
    RAW["raw schema<br/>14 tables"]
    STG["staging schema<br/>9 views"]
    ANA["analytics schema<br/>5 dims + 2 facts"]
  end

  subgraph Monitoring
    PROM["Prometheus<br/>API metrics scraping"]
    GRAF["Grafana<br/>7-panel dashboard"]
  end

  subgraph Serving
    FAPI["FastAPI<br/>16 endpoints, API key auth"]
    UI["Next.js Dashboard<br/>4 pages, dark mode"]
  end

  CSV --> BC --> RAW
  VCEP --> EC --> RAW
  FX --> EC
  RAW -->|dbt| STG -->|dbt| ANA
  ANA --> FAPI --> UI
  FAPI -->|/metrics| PROM --> GRAF
```

---

## Dashboard

These screenshots show the local Olist warehouse. Freshness alerts reflect the time since the last import. The throughput chart covers the last seven days and can be empty between runs.

<table>
  <tr>
    <td><strong>Overview</strong> — Pipeline runs, throughput, revenue trend, live activity feed</td>
    <td><strong>Pipeline</strong> — Task durations, success rates, throughput timeline, run history</td>
  </tr>
  <tr>
    <td><a href="docs/assets/overview.png"><img src="docs/assets/overview.png" alt="Overview with system metrics and revenue" width="100%"></a></td>
    <td><a href="docs/assets/pipeline.png"><img src="docs/assets/pipeline.png" alt="Pipeline success rate and task durations" width="100%"></a></td>
  </tr>
  <tr>
    <td><strong>Analytics</strong> — Revenue trends, order volume, customer growth, geographic distribution</td>
    <td><strong>Data Quality</strong> — Source freshness, row counts, stale source detection</td>
  </tr>
  <tr>
    <td><a href="docs/assets/analytics.png"><img src="docs/assets/analytics.png" alt="Monthly revenue and order volume" width="100%"></a></td>
    <td><a href="docs/assets/quality.png"><img src="docs/assets/quality.png" alt="Data quality and freshness by source" width="100%"></a></td>
  </tr>
</table>

---

## Engineering Highlights

| Capability | Implementation |
|------------|---------------|
| **Idempotency** | `ON CONFLICT DO UPDATE` upserts, `IF NOT EXISTS` DDL, checksum-based skip |
| **Incremental processing** | File MD5 tracking, API sync state, dbt `is_incremental()` |
| **Monitoring** | Prometheus metrics via `/metrics`, Grafana dashboard (7 panels), pipeline observability |
| **API security** | `X-API-Key` header auth, configurable via env (empty = disabled for dev) |
| **Real-world enrichment** | ViaCEP (geographic), ExchangeRate API (financial), rate-limited + cached |
| **Data quality** | dbt-expectations (range, row count, pattern), referential integrity, source freshness |
| **FX conversion** | `total_amount_usd` / `total_amount_eur` columns in fact tables, live rate lookup |
| **Type safety** | Explicit `dtype_specs.py` for all CSVs, TypeScript strict mode, Pydantic schemas |
| **CI/CD** | GitHub Actions (4 jobs): lint, test, Docker build validation, integration tests |
| **Containerization** | 8-service Docker Compose with healthchecks, 3 profiles, resource limits |
| **Pre-commit** | Ruff + Black hooks, `make precommit` |

---

## Tech Stack

| Layer | Technology | Purpose |
|-------|-----------|---------| 
| **Ingestion** | Python, pandas, requests | Batch CSV + API enrichment |
| **Warehouse** | PostgreSQL 16 | Raw → Staging → Analytics (star schema) |
| **Modeling** | dbt-core + dbt-expectations | SQL-based ELT with advanced quality tests |
| **Orchestration** | Apache Airflow 2.9 | 8-task DAG, daily schedule, idempotent |
| **API** | FastAPI + psycopg2 | Read-only REST, connection pooling, API key auth |
| **Frontend** | Next.js 16, TypeScript | App Router, React Query (60s polling) |
| **UI** | TailwindCSS v4, shadcn/ui, Recharts | Dark-mode-first dashboard |
| **Monitoring** | Prometheus + Grafana | HTTP metrics, latency percentiles, error rates |
| **Enrichment** | ViaCEP, ExchangeRate API | Geographic + financial data enrichment |

---

## Quick Start

### Windows without Docker

Install [uv](https://docs.astral.sh/uv/), Node.js with npm (tested with Node 24), and PostgreSQL. Start PostgreSQL on localhost port 5432 and create an `ecommerce` database. From PowerShell in the repository root, run the one-time setup.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Start-Meridian.ps1 -Setup
```

Setup installs x64 Python 3.12 through uv so the pinned pandas and psycopg2 wheels work on Windows ARM64 with x64 emulation. It creates an isolated `.venv-local`, installs the pipeline and API dependencies, and runs `npm ci`. It preserves an existing `.env`. Stop the frontend before rerunning setup.

Edit `.env` with your PostgreSQL credentials and `DATASET_PATH`. For a new warehouse, put the nine Olist CSVs in that directory and run the following once. Enrichment contacts ViaCEP and uses `EXCHANGE_RATE_API_KEY` for currency rates. Leave the key blank to skip FX requests.

```powershell
.\.venv-local\Scripts\python.exe -X utf8 -m ingestion.batch.ingest_csv
.\.venv-local\Scripts\python.exe -X utf8 -m ingestion.api.ingest_api
.\.venv-local\Scripts\python.exe -X utf8 -m scripts.materialize_models
```

For everyday use, start the API and dashboard in the background with one command.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Start-Meridian.ps1
```

Open the [dashboard](http://localhost:3000) or [API docs](http://localhost:8000/docs). The launcher checks PostgreSQL, FastAPI and Next.js. Look in `logs/local-*.log` for startup errors. Airflow, Prometheus and Grafana are separate optional services.

### Docker

```bash
git clone https://github.com/bigturtle679/Meridian.git
cd Meridian

# Place Olist CSVs in ./dataset/
# Start core services
make up              # postgres + api + frontend
make verify          # check health
make seed            # ingest + transform (first time)
make enrich          # run ViaCEP + FX enrichment
```

| Service | URL |
|---------|-----|
| Dashboard | http://localhost:3000 |
| API Docs | http://localhost:8000/docs |
| Airflow | http://localhost:8080 (run `make airflow`) |
| Prometheus | http://localhost:9090 (run `make monitoring`) |
| Grafana | http://localhost:3001 (run `make monitoring`) |

### Local Development

```bash
python -m pip install -r requirements.txt -r api/requirements.txt
cd frontend && npm ci && cd ..

# Load data
python -m ingestion.batch.ingest_csv
python -m ingestion.api.ingest_api      # ViaCEP + FX enrichment
python -m scripts.materialize_models

# Start
uvicorn api.main:app --reload       # Terminal 1
cd frontend && npm run dev          # Terminal 2
```

---

## Data Model

```mermaid
erDiagram
    dim_customers ||--o{ fact_order_items : "customer_key"
    dim_products ||--o{ fact_order_items : "product_key"
    dim_sellers ||--o{ fact_order_items : "seller_key"
    dim_dates ||--o{ fact_order_items : "order_date_key"
    dim_dates ||--o{ fact_order_payments : "order_date_key"
    dim_geography }|--|| dim_customers : "zip_code_prefix"
```

| Model | Type | Rows | Source |
|-------|------|------|--------|
| `dim_customers` | Dimension | 99,441 | Olist batch |
| `dim_products` | Dimension | 32,951 | Olist batch |
| `dim_sellers` | Dimension | 3,095 | Olist batch |
| `dim_dates` | Dimension | 1,461 | Generated (2016–2019) |
| `dim_geography` | Dimension | ~1,000 | ViaCEP enrichment |
| `fact_order_items` | Fact | 112,650 | Orders × Items (+ FX columns) |
| `fact_order_payments` | Fact | 103,886 | Order payments |

---

## Enrichment APIs

| API | Purpose | Data | Rate |
|-----|---------|------|------|
| **ViaCEP** | Geographic enrichment | City, state, region, neighborhood per CEP | ~7 req/s, top 1000 CEPs |
| **ExchangeRate** | Financial conversion | BRL → USD, BRL → EUR daily rates | 1 req/day |

> **Note**: CEP enrichment is intentionally capped at the top 1,000 most-used CEPs (by customer frequency) for demo practicality. The architecture supports full enrichment of all ~15,000 unique CEPs by adjusting the `limit` parameter.

---

## Monitoring

| Component | Port | Purpose |
|-----------|------|---------|
| **Prometheus** | 9090 | Scrapes `/metrics` from FastAPI every 15s |
| **Grafana** | 3001 | 7-panel dashboard: request rate, latency p50/p95/p99, error rate, throughput |

Start monitoring: `make monitoring`

API key auth: Set `API_KEY` in `.env` to enable `X-API-Key` header validation on protected endpoints. Leave empty to disable (default for local dev).

---

## Pipeline DAG

```mermaid
graph TD
    A[create_schemas] --> B[ingest_batch_csv]
    A --> C[enrich_cep_geography]
    A --> D[enrich_fx_rates]
    B --> F[dbt_run_staging]
    C --> F
    D --> F
    F --> G[dbt_run_analytics]
    G --> H[dbt_test]
    H --> I[create_indexes]
    H --> J[dbt_source_freshness]
```

**8 tasks** · daily schedule · `max_active_runs=1` · retries: 2 · idempotent

---

## Tradeoffs & Design Decisions

### Why PostgreSQL (not Redshift/BigQuery)?
Single-node Postgres handles the ~100K-row dataset efficiently. No cloud vendor lock-in. Identical SQL semantics between dev and production. Upgrade path is clear — swap the connection string when data exceeds 10M rows.

### Why dbt (not stored procedures)?
Version-controlled SQL transformations with built-in testing, documentation, and incremental materialization. Models are readable, testable, and portable across warehouses.

### Why real-world APIs (not synthetic)?
ViaCEP and ExchangeRate API provide coherent data that aligns with the Brazilian e-commerce dataset. Geographic enrichment adds city/state/region context. FX conversion demonstrates multi-currency analytics — both are patterns used in production data platforms.

### Why Prometheus+Grafana (not Datadog/New Relic)?
Open-source, self-hosted, zero cost. Prometheus scraping is the industry standard for containerized services. Grafana provides production-grade visualization with auto-provisioned dashboards.

### Why polling (not websockets)?
60-second React Query refetch intervals are simpler, more reliable, and sufficient for a batch pipeline that runs daily. No persistent connections to manage, no reconnection logic, no server-side event infrastructure.

### Why Docker Compose (not Kubernetes)?
Compose is the right tool for an 8-service stack. Kubernetes adds complexity (ingress, services, persistent volume claims, operators) without benefit at this scale. The compose file maps directly to production deployment.

---

## Deployment Architecture

A realistic production deployment for this platform:

| Component | Service | Rationale |
|-----------|---------|-----------| 
| **Frontend** | Vercel | Zero-config Next.js hosting, CDN, preview deploys per PR |
| **API** | Render / Fly.io | Container hosting with health checks, auto-restart, free tier |
| **PostgreSQL** | Neon / Supabase | Serverless Postgres with connection pooling, branching |
| **Airflow** | EC2 + Docker Compose | Stateful scheduler needs persistent compute; t3.medium is sufficient |
| **Monitoring** | Same EC2 instance | Prometheus + Grafana co-located with Airflow |

---

## Developer Experience

### Makefile

| Category | Commands |
|----------|----------|
| **Quality** | `make lint` · `make format` · `make test-unit` · `make ci` · `make precommit` |
| **Stack** | `make up` · `make down` · `make rebuild` · `make clean` |
| **Pipeline** | `make ingest` · `make enrich` · `make transform` · `make seed` |
| **Operations** | `make logs` · `make status` · `make verify` · `make psql` · `make airflow` · `make monitoring` |

### Local checks

Run the frontend checks from the repository root after installing dependencies. Stop the dev server before building in the same directory.

```bash
npm --prefix frontend audit
npm --prefix frontend run lint
npm --prefix frontend run typecheck
npm --prefix frontend run build
```

The full Python suite needs a populated PostgreSQL warehouse. In a separate Python 3.12 environment, install the test dependencies and fetch the dbt packages first. The tests read PostgreSQL settings from the environment or the project `.env`.

```bash
python -m pip install -r requirements.txt pytest dbt-core==1.10.23 dbt-postgres==1.11.0
dbt deps --project-dir dbt_project --profiles-dir dbt_project
python -m pytest tests -q
```

### CI/CD

| Job | Validates |
|-----|-----------|
| Backend | Ruff lint, Black format, pytest unit tests |
| Frontend | ESLint, TypeScript, Next.js production build |
| Docker | Compose config + API/frontend image builds |
| Integration | PostgreSQL connectivity + schema creation (push only) |

---

## Project Structure

```
meridian/
├── .github/workflows/ci.yml   # CI pipeline (4 jobs)
├── docker-compose.yml          # 8-service orchestration (3 profiles)
├── Dockerfile.{api,frontend,airflow}
├── Makefile                    # Developer CLI
├── .pre-commit-config.yaml     # Ruff + Black hooks
├── pyproject.toml              # Ruff, Black, mypy, pytest config
│
├── ingestion/                  # Data ingestion layer
│   ├── batch/                  # CSV loader + dtype specs
│   ├── api/                    # ViaCEP + FX enrichment clients
│   └── utils/                  # DB, logging, metrics, performance
│
├── dbt_project/models/         # Transformation models
│   ├── staging/                # 9 views (7 batch + 2 enrichment)
│   └── analytics/              # 7 tables (5 dims + 2 facts)
│
├── api/                        # FastAPI backend (16 endpoints)
│   ├── auth.py                 # API key middleware
│   └── routers/                # pipeline, health, analytics, quality
│
├── frontend/                   # Next.js 16 dashboard (4 pages)
│   ├── app/                    # App Router pages
│   ├── components/             # UI components + dashboard
│   └── lib/                    # API client, formatters
│
├── monitoring/                 # Observability stack
│   ├── prometheus/             # Scrape config
│   └── grafana/                # Dashboard + provisioning
│
├── airflow/dags/               # 8-task orchestration DAG
├── tests/                      # Unit + integration tests
└── docs/assets/                # Dashboard screenshots
```

---

## Failure Handling

| Scenario | Behavior |
|----------|----------|
| CSV file missing | Warning logged, skipped |
| Schema mismatch | `ValueError` with column diff |
| ViaCEP timeout / 5xx | Exponential backoff retry (3 attempts) |
| FX API key invalid | Warning logged, FX columns default to 0 |
| Invalid CEP | Stored with `valid=false`, excluded from dim_geography |
| Missing DB table | API returns empty response |
| Full re-run | Safe — idempotent upserts, cached enrichment |

---

## License

Educational and portfolio project.
Dataset: [Brazilian E-Commerce by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) · APIs: [ViaCEP](https://viacep.com.br) · [ExchangeRate API](https://www.exchangerate-api.com)
