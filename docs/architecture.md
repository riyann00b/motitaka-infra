# Architecture

How the services in this repo connect to each other.

## Overview

```mermaid
graph TD
    User[User / Manager Browser] -->|HTTPS| CF[Cloudflare Edge<br>Full Strict SSL]
    CF -->|Outbound Tunnel| CT[cloudflare-tunnel container]

    subgraph Shop_PC [Shop PC — Fedora Linux]
        CT --> ERP[ERPNext<br>erp.motitaka.com]
        CT --> N8N[n8n<br>automation.motitaka.com]

        N8N -->|Bench API| ERP
        N8N -->|Scheduled trigger| APIFY[Apify Scraper]
        N8N -->|Post content| POSTIZ[Postiz]
    end

    POS[Local POS Browser] -->|Direct, no internet needed| ERP
```

## Design principles

1. **One tunnel, multiple hostnames.** A single Cloudflare Tunnel routes to multiple internal services by hostname, rather than running a separate tunnel per service. See [`shared/cloudflare-tunnel/`](../shared/cloudflare-tunnel).
2. **n8n is the integration hub.** Rather than services talking to each other directly, n8n owns most cross-service automation (inventory sync → ERPNext, scraped competitor data → ERPNext, generated content → Postiz).
3. **Each service is independently deployable.** Nothing in `n8n/` or `postiz/` hard-depends on `erpnext/` being up — workflows fail gracefully and retry rather than assuming availability.
4. **LAN-first for anything POS-critical.** ERPNext billing must work even if the internet or tunnel is down — see [`erpnext/docs/installation.md`](../erpnext/docs/installation.md) for the dual local/production scenario split.

## Adding a new service

1. Create `<service-name>/` at the repo root with its own `README.md`, `compose/`, and `.env.example`.
2. If it needs external access, add a public hostname entry to the shared tunnel config rather than provisioning a new tunnel.
3. Document the new data flow here.
