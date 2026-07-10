# Apify Scraper

Competitor price/stock scraping actors for Moti Taka, triggered on a schedule via n8n.

## Status

🚧 Not yet documented in this repo — placeholder structure.

## Planned contents

- `actors/` — Apify actor configs/scripts for each competitor source being scraped
- `.env.example` — Apify API token and actor-specific config

## Data flow

Scraped data → n8n workflow → written into ERPNext (or a staging table) for pricing/inventory comparison. See [`../docs/architecture.md`](../docs/architecture.md).

## See also

- [`../n8n/`](../n8n) — schedules and orchestrates these actors
- [`../erpnext/`](../erpnext) — where scraped data ultimately lands
