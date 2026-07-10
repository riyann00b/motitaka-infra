# Configuration

## Configuration Reference

| Variable | Scenario | Purpose |
|---|---|---|
| `CUSTOM_IMAGE` / `CUSTOM_TAG` | Both | Which custom image and version to run |
| `PULL_POLICY=missing` | Both | Uses the locally built image without forcing a registry pull |
| `DB_PASSWORD` | Both | MariaDB root password — must match `--db-root-password` at site creation |
| `FRAPPE_SITE_NAME_HEADER` | Both | Routes incoming hostless/IP requests to the `frontend` site |
| `CLIENT_MAX_BODY_SIZE` | Both | Max upload size through Nginx (e.g. attachments, imports) |
| `GUNICORN_WORKERS` / `GUNICORN_THREADS` / `GUNICORN_TIMEOUT` | Both | Backend concurrency and timeout tuning |
| `MIGRATE_SITES` | Both | Enables the automatic migrator container on startup |
| `UPSTREAM_REAL_IP_*` | B only | Recovers the real client IP from behind the Cloudflare Tunnel |

---

## Compose Overrides Reference

`frappe_docker` ships several override files under `overrides/`. This guide uses `compose.mariadb.yaml`, `compose.redis.yaml`, `compose.noproxy.yaml`, and (Scenario B) `compose.migrator.yaml`. The rest are here for reference if your setup grows beyond these two scenarios.

| Override | Purpose |
|---|---|
| `compose.mariadb.yaml` | Add containerized MariaDB *(used)* |
| `compose.redis.yaml` | Add containerized Redis *(used)* |
| `compose.noproxy.yaml` | Expose ERPNext directly on port 8080 *(used)* |
| `compose.migrator.yaml` | Auto-run `bench migrate` on container start *(used, Scenario B)* |
| `compose.mariadb-shared.yaml` | MariaDB on a shared network (multi-bench) |
| `compose.https.yaml` | Traefik HTTPS + automatic redirect |
| `compose.nginxproxy.yaml` | nginx-proxy, HTTP only |
| `compose.nginxproxy-ssl.yaml` | nginx-proxy HTTPS + acme-companion |
| `compose.multi-bench.yaml` | Multi-bench shared network |
| `compose.multi-bench-ssl.yaml` | SSL for multi-bench |
| `compose.custom-domain.yaml` | Route a custom domain to an existing site |

---

