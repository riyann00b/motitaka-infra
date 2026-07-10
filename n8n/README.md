# n8n

Automation hub for Moti Taka's infrastructure — inventory sync, content generation triggers, and competitor scraping orchestration. See [`../docs/architecture.md`](../docs/architecture.md) for how n8n connects to the other services in this repo.

## Status

🚧 Not yet documented in this repo — deployment exists but hasn't been written up here yet. This is a placeholder structure, filled in incrementally as workflows are stabilized and exported.

## Planned contents

- `compose/compose.yaml` — n8n Docker Compose service definition
- `compose/.env.example` — required environment variables (encryption key, webhook URL, timezone, etc.)
- `workflows/` — exported workflow JSONs:
  - Inventory sync (ERPNext ↔ POS)
  - Social content generation triggers (→ Postiz)
  - Scheduled competitor scraping (→ Apify)

## Quick start (once populated)

```bash
cd n8n/compose
cp .env.example .env
# edit .env with real values
docker compose up -d
```

## See also

- [`../erpnext/`](../erpnext) — the ERP instance n8n integrates with
- [`../apify-scraper/`](../apify-scraper) — scraping actors n8n triggers
- [`../postiz/`](../postiz) — content scheduler n8n posts to
