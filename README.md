# Eaglehunt

Eaglehunt is a self-hosted workspace for coordinating AI agents, shared knowledge, connectors, and human approvals.
It combines a FastAPI backend, Next.js web application, PostgreSQL/pgvector storage, and optional agent runtimes.

## Upstream Attribution

Eaglehunt is a prepared, visibly rebranded deployment of [seanpurvisai/demarly](https://github.com/seanpurvisai/demarly).
The original [LICENSE](LICENSE), copyright notices, and internal module/database identifiers are preserved.

## Live Links

- Live App: **[Not published yet — add production URL]**
- Health Check: **[Not published yet — add `/api/health` URL]**
- 2-minute Demo Video: **[Placeholder — add recording link]**

## Architecture Overview

- `api/` — Python/FastAPI application, migrations, authentication, MCP, connectors, and jobs.
- `web/` — Next.js frontend for Desk, agent map, connectors, knowledge, and approvals.
- `db/` — PostgreSQL migration files.
- `bridge/` — local CLI-agent bridge.
- `runtime/managed-agent/` — managed-agent runtime package.
- `vps-connector/` — Go connector for agents running on a VPS.
- `deploy/cloudflare/` — Cloudflare Worker and Docker build assets.
- `docker-compose.yml` — local PostgreSQL and optional full self-hosted stack.

## What Was Customized & Hardened

- Visible product branding was changed to Eaglehunt in the web product metadata, brand configuration, not-found screen, web package metadata, and Compose project name.
- The README was rewritten for portfolio presentation and includes upstream attribution, deployment placeholders, architecture, and configuration guidance.
- Repository hygiene was verified: `.env`, dotenv variants, key/certificate files, credentials, runtime data, dumps, and local build output are ignored; no tracked dotenv or secret files were found.
- Compose already uses restart policies, healthchecks, and loopback-only host bindings by default. PostgreSQL is not bound to a public interface unless an operator explicitly overrides `DB_BIND`.

## Local Setup

Requirements: Git, Docker Compose v2.23+, `uv`, and Node 24 with npm.

```sh
git clone https://github.com/eaglebytes-studio/eaglehunt.git eaglehunt
cd eaglehunt
uv run --project api python -m demarly.scripts.init_env
docker compose --profile full up -d --build --wait
```

Open `http://localhost:8080`. For frontend/backend development, install `web/` and `api/` dependencies and run `uv run python -m demarly.scripts.dev` from `api/`; the web app runs at `http://localhost:3100` and the API at `http://localhost:8100`.

## Environment Variables

Copy `.env.example` to `.env`. It contains placeholders only; generate real values locally and never commit `.env`.

| Variable | Purpose / local default |
|---|---|
| `AUTH_MODE` | `local` for development; Compose hosted mode uses `password`. |
| `OWNER_PASSWORD_HASH` | Generated owner-password hash; required for hosted password mode. |
| `SECRETS_KEY` | Generated Fernet key for encrypted credentials; required for hosted mode. |
| `PUBLIC_API_URL`, `PUBLIC_WEB_URL` | Browser/API origins; local defaults are `http://localhost:8100` and `http://localhost:3100`. |
| `DEMARLY_PUBLIC_URL` | Public HTTPS origin for the full Compose proxy. |
| `POSTGRES_PASSWORD` | PostgreSQL password; set a random value for deployment. |
| `DB_BIND`, `DB_PORT` | Local database binding; keep `DB_BIND` at `127.0.0.1` or unset. |
| `DATABASE_URL` | PostgreSQL connection URL; local example targets port `5433`. |
| `MCP_ORIGINS`, `WEB_ORIGINS` | Allowed browser/client origins. |
| `COMPOSIO_API_KEY` | Optional real connector catalogue key. |
| `ROUTER_MODEL_BASE_URL`, `ROUTER_MODEL_API_KEY`, `ROUTER_MODEL` | Optional OpenAI-compatible routing model. |
| `EMBEDDINGS_BASE_URL`, `EMBEDDINGS_API_KEY`, `EMBEDDINGS_MODEL` | Optional embeddings service. |
| `STORAGE_BACKEND`, `R2_BUCKET`, `R2_ENDPOINT_URL`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY` | Local disk or private S3-compatible blob storage. |
| `CONNECTORS_DEMO` | `1` enables the offline demo connector catalogue. |
| `DEMARLY_MANAGED_AGENTS_PROVIDER` | Optional `fake` simulator or `boat` managed-agent provider. |
| `AUTO_MIGRATE`, `JOBS_WORKER`, `JOBS_CONCURRENCY`, `LOG_LEVEL` | API runtime controls; see `.env.example` for all optional settings. |

The complete, authoritative variable list is `.env.example`; blank values there are intentional placeholders.

## Production Deployment Checklist

1. Set `AUTH_MODE=password`, a generated `OWNER_PASSWORD_HASH`, a generated `SECRETS_KEY`, and a strong `POSTGRES_PASSWORD`.
2. Set `DEMARLY_PUBLIC_URL` to the final HTTPS origin and configure `MCP_ORIGINS`/`WEB_ORIGINS` as needed.
3. Keep PostgreSQL on the internal Docker network; do not set `DB_BIND=0.0.0.0` on a public VPS.
4. Put TLS termination, DNS, backups, monitoring, and firewall rules in front of the Compose proxy.
5. Replace the three Live Links placeholders after the VPS and demo recording are available.
