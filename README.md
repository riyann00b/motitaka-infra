# motitaka-infra

Self-hosted infrastructure for Moti Taka — a women's retail clothing business. This repo documents and version-controls every service in the stack: ERPNext for operations, n8n for automation, Postiz for social scheduling, and Apify for competitor scraping.

Each service is self-contained under its own directory with its own `README.md`, Compose files, and `.env.example`. Clone the whole repo, or cherry-pick a single service directory if you only need one piece.

## Services

| Service | Purpose | Status |
|---|---|---|
| [`erpnext/`](./erpnext) | Inventory, billing, GST compliance, HR — core ERP | Active |
| [`n8n/`](./n8n) | Automation pipelines — inventory sync, content, scraping triggers | Active |
| [`postiz/`](./postiz) | Social media content scheduling | Active |
| [`apify-scraper/`](./apify-scraper) | Competitor price/stock scraping actors | Active |

## Architecture

See [`docs/architecture.md`](./docs/architecture.md) for how these services connect — shared Cloudflare Tunnel, internal Docker networking, and data flow between them.

## Quick start

Every service follows the same pattern:

1. `cd <service>/`
2. Read that service's `README.md`
3. Copy `.env.example` → `.env`, fill in real values
4. Follow the deployment steps in that service's docs

## Secrets

No `.env` file, token, password, or credential is committed to this repo — only `.env.example` templates. See [`docs/secrets-management.md`](./docs/secrets-management.md) for how secrets are handled locally.

## License

See [`LICENSE`](./LICENSE).
