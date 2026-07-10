# Workflows

Exported n8n workflow JSONs go here. Export from the n8n UI via **Download** on each workflow, then commit the JSON.

> [!WARNING]
> n8n workflow exports can embed credential IDs and, depending on export settings, other sensitive references. Review each export before committing — strip or placeholder any embedded credentials.

## Naming convention

`<domain>-<purpose>.json`, e.g.:
- `inventory-erpnext-pos-sync.json`
- `content-social-generation-trigger.json`
- `scraping-competitor-schedule.json`
