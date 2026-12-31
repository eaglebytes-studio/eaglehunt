# Eaglehunt

Eaglehunt is a self-hosted workspace for coordinating AI agents, shared knowledge, connectors, and human approvals.
It combines a FastAPI backend, Next.js web application, PostgreSQL/pgvector storage, and optional agent runtimes.

## Live Links

- Live App: **Pending live deployment**
- Health Check: **Pending live deployment**
- 2-minute Demo Video: **Pending live deployment**

## What it does

- **Shared desk:** ask one agent or coordinate several agents in a single thread.
- **Agent map:** view connected agents in an interactive map or list layout.
- **Connectors:** share app connections with selected agents while requiring approval for writes.
- **Knowledge base:** manage linked pages, uploads, structured records, retrieval, and change history.
- **Handoffs and approvals:** route work between agents and review proposed actions.
- **MCP endpoint:** expose agent-specific links over Streamable HTTP with configurable authentication.
- **Optional managed agents:** provision and monitor dedicated agent computers through a supported provider.

## Explore the workspace

After starting Docker Compose, open `http://localhost:8080`. The workspace provides a shared desk,
agent map, knowledge base, connectors, handoffs, and approval queues. The development sample routes are
available under `/dev`, including `/dev/map`.

## Architecture

- **Web:** Next.js frontend in `web/` for the desk, map, connectors, knowledge, and approvals.
- **API:** FastAPI service in `api/` for authentication, MCP, jobs, integrations, and application logic.
- **Database:** PostgreSQL with pgvector, migrations in `db/`.
- **Bridge:** local CLI-agent bridge in `bridge/`.
- **Managed runtime:** Node runtime in `runtime/managed-agent/`.
- **VPS connector:** Go service in `vps-connector/` for outbound VPS connectivity.
- **Deployment:** Docker and Cloudflare assets in `deploy/cloudflare/` plus the root Compose stack.

## Project layout

| Path | Role |
|---|---|
| `api/` | Python/FastAPI backend, tests, migrations integration, and feature modules |
| `web/` | Next.js application and frontend tests |
| `db/` | Database migrations |
| `bridge/` | Local agent bridge package |
| `runtime/managed-agent/` | Managed-agent runtime |
| `vps-connector/` | Go VPS connector |
| `deploy/cloudflare/` | Cloudflare Worker and Docker build assets |
| `docs/` | Product, build, and operational guides |
| `tools/` | Development and fake-agent utilities |
| `docker-compose.yml` | Local database and optional full self-hosted stack |
| `.env.example` | Complete configuration reference with placeholders |

## Supported agents

Eaglehunt does not perform agent reasoning. Agents continue working in their existing platforms and
connect through an MCP link, bridge, mailbox, or VPS connector.

| Agent type | Connection | Status |
|---|---|---|
| Cloud agent platforms | MCP connector or OAuth | Beta/experimental, depending on platform |
| Claude Code, Codex, or Hermes CLI | Remote MCP or local bridge | Experimental |
| Hermes on a VPS | VPS connector and Runs API | Beta |
| Other VPS agents | VPS connector over stdio/MCP | Beta |
| Managed agent | Dedicated VM with a supported model provider | Experimental |

## Configuration

Copy `.env.example` to `.env`. The example file contains placeholders only; generate real values locally
and never commit `.env`.

| Variable | Purpose |
|---|---|
| `AUTH_MODE` | `local` for development; hosted deployments use `password`. |
| `OWNER_PASSWORD_HASH` | Generated owner-password hash for hosted authentication. |
| `SECRETS_KEY` | Fernet key used to encrypt stored credentials and sessions. |
| `PUBLIC_API_URL`, `PUBLIC_WEB_URL` | API and browser origins. |
| `DEMARLY_PUBLIC_URL` | Public HTTPS origin for the Compose proxy. |
| `POSTGRES_PASSWORD` | PostgreSQL password; use a strong random value in production. |
| `DB_BIND`, `DB_PORT` | Local database binding; keep `DB_BIND` loopback-only. |
| `DATABASE_URL` | PostgreSQL connection URL. |
| `MCP_ORIGINS`, `WEB_ORIGINS` | Allowed client and browser origins. |
| `COMPOSIO_API_KEY` | Optional live connector catalogue key. |
| `ROUTER_MODEL_*` | Optional OpenAI-compatible routing model settings. |
| `EMBEDDINGS_*` | Optional embeddings service settings. |
| `STORAGE_BACKEND` and `R2_*` | Local disk or private S3-compatible blob storage. |
| `CONNECTORS_DEMO` | Enables the offline demo connector catalogue when set to `1`. |
| `DEMARLY_MANAGED_AGENTS_PROVIDER` | Optional `fake` simulator or `boat` provider. |

See `.env.example` for the complete authoritative variable list and defaults.

Legacy `DEMARLY_*` environment variable prefixes are retained for runtime compatibility with the underlying container image and API.

### Preserved `DEMARLY_*` environment keys

These names are technical compatibility identifiers and are intentionally unchanged:

| Key | Used for |
|---|---|
| `DEMARLY_PUBLIC_URL`, `DEMARLY_BIND`, `DEMARLY_PORT` | Public origin and host binding/port for the Compose proxy. |
| `DEMARLY_FEATURES`, `DEMARLY_NO_ENV_FILE` | Feature loading and local environment-file behavior. |
| `DEMARLY_MCP_URL`, `DEMARLY_MCP_TOKEN` | Fake-agent MCP endpoint and bearer token. |
| `DEMARLY_AGENT_NAME`, `DEMARLY_MAILBOX_MODE`, `DEMARLY_WAKE_KEY`, `DEMARLY_POLL_SECONDS` | Fake-agent mailbox identity, mode, wake authentication, and polling. |
| `DEMARLY_MANAGED_AGENTS_PROVIDER`, `DEMARLY_COMPUTER_PROVIDER` | Managed-agent and computer provider selection. |
| `DEMARLY_FAKE_PROVIDER_STEP_SECONDS`, `DEMARLY_FAKE_PROVIDER_PROVISION_POLLS` | Fake managed-agent timing controls. |
| `DEMARLY_BOAT_API_KEY`, `DEMARLY_BOAT_ORG`, `DEMARLY_BOAT_BASE_URL`, `DEMARLY_BOAT_SIZE` | Boat provider connection and VM sizing. |
| `DEMARLY_BOAT_NETWORK_JSON`, `DEMARLY_BOAT_LIVE` | Boat network configuration and live-provider mode. |
| `DEMARLY_BOAT_RELEASE_DIR`, `DEMARLY_BOAT_RELEASE_PATH`, `DEMARLY_BOAT_RELEASE_VERSION`, `DEMARLY_BOAT_RELEASE_SHA256` | Managed-agent release selection and verification. |
| `DEMARLY_BOAT_SCREEN_TOOLS_DIR`, `DEMARLY_BOAT_SCREEN_TOOLS_PATH`, `DEMARLY_BOAT_SCREEN_TOOLS_SHA256` | Optional screen-tools bundle selection and verification. |

## Self-hosting and security

1. Set `AUTH_MODE=password`, generate `OWNER_PASSWORD_HASH` and `SECRETS_KEY`, and choose a strong
   `POSTGRES_PASSWORD`.
2. Set the final HTTPS origin and allowed MCP/browser origins.
3. Keep PostgreSQL on the internal Docker network. Do not expose it with `DB_BIND=0.0.0.0` on a VPS.
4. Put TLS termination, DNS, firewall rules, backups, and monitoring in front of the Compose proxy.
5. Rotate credentials if they are ever exposed; do not store secrets in Git or in container images.

Compose includes restart policies, healthchecks, and loopback-only host bindings by default.

## Local setup

Requirements: Git, Docker Compose v2.23+, `uv`, and Node 24 with npm.

```sh
git clone https://github.com/eaglebytes-studio/eaglehunt.git eaglehunt
cd eaglehunt
uv run --project api python -m demarly.scripts.init_env
docker compose --profile full up -d --build --wait
```

Open `http://localhost:8080`. For local development, start PostgreSQL with Docker and run
`uv run python -m demarly.scripts.dev` from `api/`; the web app runs at `http://localhost:3100`.

## Upstream Attribution

This repository is a prepared, visibly rebranded deployment of the upstream project:
[upstream repository](https://github.com/seanpurvisai/demarly).
The original [LICENSE](LICENSE), copyright notices, and internal module/database identifiers are preserved.
