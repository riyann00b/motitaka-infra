# Network Topology

## Docker networks

| Network | Services | Purpose |
|---|---|---|
| `erpnext_default` | ERPNext stack (backend, frontend, db, redis, cloudflare-tunnel) | Internal ERPNext communication |
| `n8n_default` | n8n, its own Postgres/SQLite | n8n internals |
| shared bridge (if used) | n8n ↔ ERPNext backend | Only if n8n calls ERPNext's REST/Bench API directly rather than through the public hostname |

> Fill this in as services are actually deployed — this is a starting template, not a description of a running system yet.

## Ports

| Service | Internal port | Exposed on host? | Notes |
|---|---|---|---|
| ERPNext frontend | 8080 | Yes (LAN scenario only) | See `erpnext/docs/installation.md` |
| n8n | 5678 | No — tunnel only | |
| Postiz | TBD | No — tunnel only | |

## Cloudflare Tunnel hostnames

| Hostname | Routes to | Service |
|---|---|---|
| `erp.motitaka.com` | `frontend:8080` | ERPNext |
| `automation.motitaka.com` | `n8n:5678` | n8n (if externally exposed) |

Update this table as real hostnames are added to [`shared/cloudflare-tunnel/`](../shared/cloudflare-tunnel).
