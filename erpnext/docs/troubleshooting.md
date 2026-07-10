# Troubleshooting & FAQ

## Troubleshooting

### Database & backend

**"Access denied for user 'root'" during site creation or migration**
Cause: the `--db-root-password` used doesn't exactly match `DB_PASSWORD` in `.env`.

```bash
# Fresh setup, no real data yet — safe to reset
docker compose --project-name erpnext down -v
docker compose --project-name erpnext up -d

# Existing data — verify manually instead
docker compose --project-name erpnext exec db mariadb -u root -p
```

**Gunicorn timeout / 504 Gateway Timeout**
Cause: large reports, imports, or app installs exceeding the Gunicorn timeout.

```env
GUNICORN_TIMEOUT=300
```
Regenerate the relevant compose file, then:
```bash
docker compose --project-name erpnext up -d --force-recreate
```

**"App not found" during `bench install-app`**
Cause: the app wasn't included in `apps.json` at `docker build` time — this is the immutability rule from [Concepts to Understand](../README.md#concepts-to-understand) biting you.
Fix: add it to `apps.json`, rebuild the image, recreate the stack, then retry.

**Custom app not installing after an upgrade**
Cause: the app's branch doesn't have a version matching the new ERPNext release.

```bash
git ls-remote --heads https://github.com/your-username/your-app | grep version
docker compose --project-name erpnext logs backend | grep "your-app"
```

**Helpdesk install fails: `ModuleNotFoundError: No module named 'telephony'`**
Cause: `helpdesk` (`main` branch) has a migration patch that force-installs a `telephony` app even if you don't need call features. This is a known upstream issue.
Fix: add `telephony` to `apps.json`, rebuild, then reinstall or run `bench migrate` to resume.

### Print Designer / Chromium

**Symptoms:** printing from `print_designer` fails or produces blank output; logs reference a missing Chromium binary; the app tries to download its own Chromium copy even though one is already installed on the image.

**Cause:** the image is missing the Chromium dependency, or bench isn't configured with the path to the system binary.

**Step 1 — Set the Chromium path in `common_site_config.json`**

```bash
docker exec -u 0 -it erpnext-backend-1 bash
# Podman: podman exec -u 0 -it erpnext_backend_1 bash

cd /home/frappe/frappe-bench/sites
vim common_site_config.json
```

Ensure these keys are present (adjust `host_name` and `default_site` to your environment):

```json
{
  "chromium_binary_path": "/usr/bin/chromium",
  "chromium_path": "/usr/bin/chromium",
  "db_host": "db",
  "db_port": 3306,
  "default_site": "erp.your-domain.com",
  "host_name": "http://erpnext-frontend-1:8080",
  "redis_cache": "redis://redis-cache:6379",
  "redis_queue": "redis://redis-queue:6379",
  "redis_socketio": "redis://redis-queue:6379",
  "socketio_port": 9000
}
```

**Step 2 — Bake Chromium into the custom image**

In `images/layered/Containerfile`, after the WeasyPrint dependencies section, add:

```dockerfile
RUN apt-get update && apt-get install -y chromium && apt-get clean
```

Or install it directly inside a running container for a quick test (remember: this is temporary and will not survive a container restart per the immutability rule):

```bash
apt-get update && apt-get install -y chromium && apt-get clean
```

**Step 3 — Set the Chromium path via the configurator**

In your compose file, append this to the `configurator` service's `command`:

```bash
bench set-config -g chromium_binary_path /usr/bin/chromium
```

### Scenario B — Cloudflare Tunnel

**Cloudflare Tunnel connection lost**
Cause: token expired, or the tunnel service crashed.

```bash
docker compose --project-name erpnext -f ~/gitops/compose.production.yaml logs cloudflare-tunnel
```
Regenerate the token from the Cloudflare dashboard, update `compose.tunnel.yaml`, then:
```bash
docker compose --project-name erpnext -f ~/gitops/compose.production.yaml restart cloudflare-tunnel
```

---

## FAQ

**Can I run both scenarios on the same host?**
Not simultaneously against the same site. You can maintain both `.env`/compose files, but only bring one stack up at a time under the `erpnext` project name.

**Why does Scenario B still include `compose.noproxy.yaml`?**
Because Cloudflare Tunnel talks to the `frontend` container directly over the internal Docker network — it doesn't need an additional reverse proxy layer like Traefik unless you're managing local SSL certificates manually, which this setup doesn't do.

---

