# Installation

## Building the Custom Image

This step is shared by both scenarios. The apps defined here are the **only** apps you can install later — see [Concepts to Understand](../README.md#concepts-to-understand) for why.

### Define custom apps

```bash
cd ~/frappe_docker
zed apps.json
```

```json
[
  { "url": "https://github.com/frappe/erpnext", "branch": "version-16" },
  { "url": "https://github.com/frappe/payments", "branch": "version-16" },
  { "url": "https://github.com/resilient-tech/india-compliance", "branch": "version-16" },
  { "url": "https://github.com/frappe/india-payroll", "branch": "version-16-hotfix" },
  { "url": "https://github.com/frappe/erpnext-shipping", "branch": "version-16" },
  { "url": "https://github.com/frappe/ecommerce_integrations", "branch": "version-16-hotfix" },
  { "url": "https://github.com/frappe/print_designer", "branch": "develop" }
]
```

> [!TIP] 
> **Adding more apps later (hrms, crm, helpdesk, insights, telephony)**
> These weren't in this build but were evaluated separately. If you add them, follow the same pattern — one object per app in `apps.json`, then rebuild. Two things to check first: `hrms`'s `version-16` branch has had open compatibility issues against Frappe v16, and `helpdesk` (`main` branch) has a migration patch that force-installs a `telephony` app — add `telephony` to `apps.json` alongside `helpdesk` or the install will fail with `ModuleNotFoundError: No module named 'telephony'`.

> [!NOTE]
> Branches like `version-16-hotfix` aren't official upstream branch names for every app — verify with `git ls-remote --heads <repo-url>` before every image build, since upstream branches get renamed or removed without notice.

### Build with BuildKit

BuildKit's `--secret` mount ensures `apps.json` (which may reference private repo tokens) never leaks into the image's layer history.

```bash
cd ~/frappe_docker

docker build \
  --no-cache \
  --build-arg=FRAPPE_PATH=https://github.com/frappe/frappe \
  --build-arg=FRAPPE_BRANCH=version-16 \
  --secret id=apps_json,src=apps.json \
  --tag riyann00b/erpnext:16.26.2 \
  --file images/layered/Containerfile .
```

---

## Scenario A: Local / LAN Installation

### 1. Configure environment variables

```bash
cp ~/frappe_docker/example.env ~/gitops/local_erpnext.env
zed ~/gitops/local_erpnext.env
```

```env
# ==========================================
# REQUIRED FRAPPE VARIABLES
# (Required by the base compose template even if overridden by custom image)
# ==========================================
FRAPPE_PATH=https://github.com/frappe/frappe
FRAPPE_BRANCH=version-16
ERPNEXT_VERSION=v16.26.2

# ==========================================
# IMAGE CONFIGURATION
# Instructs Docker to use your baked image instead of the official ones.
# PULL_POLICY=missing prevents it from trying to pull from Docker Hub.
# ==========================================
CUSTOM_IMAGE=riyann00b/erpnext
CUSTOM_TAG=16.26.2
PULL_POLICY=missing
RESTART_POLICY=unless-stopped

# ==========================================
# DATABASE CONFIGURATION
# (DB_HOST and DB_PORT are deliberately omitted — compose.mariadb.yaml
# sets them automatically to the internal Docker service names 'db' and '3306')
# ==========================================
DB_PASSWORD=ReplaceWithAStrongPassword

# ==========================================
# SITE ROUTING & PROXY
# Forces requests from 'localhost' or '192.168.x.x' to resolve to the 'frontend' site
# ==========================================
FRAPPE_SITE_NAME_HEADER=frontend
CLIENT_MAX_BODY_SIZE=50m

# ==========================================
# BACKEND (GUNICORN) TUNING
# Formula: (2 x Cores) + 1. Set to 4 for a typical 2-core local test VM.
# ==========================================
GUNICORN_WORKERS=4
GUNICORN_THREADS=4
GUNICORN_TIMEOUT=180

# ==========================================
# AUTOMATED MIGRATIONS
# true = migrations run automatically on container start (see compose.migrator.yaml note below)
# ==========================================
MIGRATE_SITES=true
```

> [!WARNING]
> `DB_PASSWORD` above must exactly match the `--db-root-password` you pass during site creation in step 3. A mismatch is the #1 cause of `Access denied for user 'root'` — see [Troubleshooting](./troubleshooting.md).

### 2. Generate the Compose file and deploy

```bash
cd ~/frappe_docker

docker compose --env-file ~/gitops/local_erpnext.env \
  -f compose.yaml \
  -f overrides/compose.mariadb.yaml \
  -f overrides/compose.redis.yaml \
  -f overrides/compose.noproxy.yaml \
  config > ~/gitops/compose.local.yaml

docker compose --project-name erpnext -f ~/gitops/compose.local.yaml up -d
```

> [!WARNING] 
> **The Configurator Container**
> Do **not** run `bench new-site` immediately. Frappe Docker launches a temporary `configurator` container on startup that generates `common_site_config.json`, linking Redis and MariaDB. **Wait ~10–15 seconds** for it to exit with code `0` before continuing.

### 3. Create the site and install apps

```bash
set -x DB_PASSWORD ReplaceWithAStrongPassword

docker compose --project-name erpnext exec backend bench new-site frontend \
  --mariadb-user-host-login-scope="172.%.%.%" \
  --db-root-username=root \
  --db-root-password "$DB_PASSWORD" \
  --admin-password "$DB_PASSWORD" \
  --install-app erpnext
```

```fish
for app in payments india_compliance india_payroll erpnext_shipping ecommerce_integrations print_designer
    echo "Installing $app..."
    docker compose --project-name erpnext exec backend bench --site frontend install-app $app
    if test $status -ne 0
        echo "FAILED: $app — stopping here"
        break
    end
end
```

---

## Scenario B: Production Installation (Cloudflare)

### 1. Configure Cloudflare

1. **SSL/TLS mode** — under `motitaka.com` → **SSL/TLS**, set encryption mode to **Full (Strict)**.
2. **Create the tunnel** — **Zero Trust → Networks → Tunnels → Add a Tunnel**, choose **Cloudflared**. Copy the token that appears after `--token`.
3. **Map public hostname** — Subdomain: `erp`, Domain: `motitaka.com`, Type: `HTTP`, URL: `frontend:8080`.

### 2. Configure environment variables

```bash
zed ~/gitops/production_erpnext.env
```

```env
# ==========================================
# REQUIRED FRAPPE VARIABLES
# ==========================================
FRAPPE_PATH=https://github.com/frappe/frappe
FRAPPE_BRANCH=version-16
ERPNEXT_VERSION=v16.26.2

# ==========================================
# IMAGE CONFIGURATION
# ==========================================
CUSTOM_IMAGE=riyann00b/erpnext
CUSTOM_TAG=16.26.2
PULL_POLICY=missing
RESTART_POLICY=unless-stopped

# ==========================================
# DATABASE CONFIGURATION
# (Must match your bench new-site --db-root-password command)
# ==========================================
DB_PASSWORD=ReplaceWithAStrongProductionPassword

# ==========================================
# SITE ROUTING & PROXY
# Cloudflare hits 'frontend:8080' internally — this tells ERPNext which
# site directory to serve for that request.
# ==========================================
FRAPPE_SITE_NAME_HEADER=frontend
CLIENT_MAX_BODY_SIZE=100m

# ==========================================
# REAL IP CONFIGURATION (CRITICAL FOR CLOUDFLARE TUNNEL)
# Trusts the internal Docker subnet and extracts the real user IP
# from Cloudflare's X-Forwarded-For header — without this, every
# request in your logs appears to come from the tunnel container.
# ==========================================
UPSTREAM_REAL_IP_ADDRESS=172.0.0.0/8
UPSTREAM_REAL_IP_HEADER=X-Forwarded-For
UPSTREAM_REAL_IP_RECURSIVE=on

# ==========================================
# BACKEND (GUNICORN) TUNING
# Increased timeout for heavy production data imports and long reports
# ==========================================
GUNICORN_WORKERS=4
GUNICORN_THREADS=4
GUNICORN_TIMEOUT=300

# ==========================================
# AUTOMATED MIGRATIONS
# ==========================================
MIGRATE_SITES=true
```

### 3. Define the tunnel service

```bash
zed ~/gitops/compose.tunnel.yaml
```

```yaml
services:
  cloudflare-tunnel:
    image: cloudflare/cloudflared:latest
    restart: unless-stopped
    command: tunnel --no-autoupdate run --token YOUR_CLOUDFLARE_TUNNEL_TOKEN
```

> [!TIP]
> Pin `cloudflare/cloudflared:latest` to a specific version tag for a production shop machine — an unannounced major-version bump could break the tunnel silently on a restart.

### 4. Generate the Compose file and deploy

```bash
cd ~/frappe_docker

docker compose --env-file ~/gitops/production_erpnext.env \
  -f compose.yaml \
  -f overrides/compose.mariadb.yaml \
  -f overrides/compose.redis.yaml \
  -f overrides/compose.noproxy.yaml \
  -f ~/gitops/compose.tunnel.yaml \
  -f overrides/compose.migrator.yaml \
  config > ~/gitops/compose.production.yaml

docker compose --project-name erpnext -f ~/gitops/compose.production.yaml up -d
```

> [!NOTE] 
> **Automated Migrations**
> `overrides/compose.migrator.yaml` adds a dedicated migrator container that runs `bench migrate` automatically on startup — this is why `MIGRATE_SITES=true` is set above. It removes the need to run migrations manually after every upgrade (see [Upgrading](#upgrading)).

> [!WARNING] 
> **The Configurator Container**
> Wait ~10–15 seconds for the database to boot and the `configurator` container to exit before creating the site.

### 5. Create the site and install apps

```bash
set -x DB_PASSWORD ReplaceWithAStrongProductionPassword

docker compose --project-name erpnext exec backend bench new-site frontend \
  --mariadb-user-host-login-scope="172.%.%.%" \
  --db-root-username=root \
  --db-root-password "$DB_PASSWORD" \
  --admin-password "$DB_PASSWORD" \
  --install-app erpnext
```

```fish
for app in payments india_compliance india_payroll erpnext_shipping ecommerce_integrations print_designer
    echo "Installing $app..."
    docker compose --project-name erpnext exec backend bench --site frontend install-app $app
    if test $status -ne 0
        echo "FAILED: $app — stopping here"
        break
    end
end
```

### 6. Harden the firewall

Since the tunnel is outbound-only, lock down external inbound traffic:

```bash
sudo firewall-cmd --permanent --zone=public --remove-service=http
sudo firewall-cmd --permanent --zone=public --remove-service=https
sudo firewall-cmd --reload
```

---

