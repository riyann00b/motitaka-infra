# Maintenance, Backups & Upgrading

## Maintenance & Backups

### Manual backup

```bash
docker compose --project-name erpnext exec backend \
  bench --site frontend backup --with-files
```

Backups are stored inside the container at:
`/home/frappe/frappe-bench/sites/frontend/private/backups/`

### Copy a backup to the host

```bash
docker cp erpnext-backend-1:/home/frappe/frappe-bench/sites/frontend/private/backups \
  ~/gitops/backups
```

### Automated host backup (cron + Bash)

This one is intentionally written in Bash, not Fish — cron invokes scripts through `/bin/bash` directly, so writing it in Fish would need extra shell-selection plumbing for no benefit.

**Create `~/auto_backup.sh`:**

```bash
#!/bin/bash

HOST_BACKUP_DIR="$HOME/Documents/backups"
CONTAINER="erpnext-backend-1"
SITE="frontend"

TIMESTAMP=$(date +"%Y-%m-%d_%H-%M")
TARGET_DIR="$HOST_BACKUP_DIR/$TIMESTAMP"
LOG_FILE="$HOME/backup.log"

echo "[$TIMESTAMP] Starting backup..." >> "$LOG_FILE"

docker exec "$CONTAINER" bench --site "$SITE" backup --with-files >> "$LOG_FILE" 2>&1 \
  || { echo "Backup failed" >> "$LOG_FILE"; exit 1; }

mkdir -p "$TARGET_DIR"
docker cp "$CONTAINER":/home/frappe/frappe-bench/sites/$SITE/private/backups/. "$TARGET_DIR/" >> "$LOG_FILE" 2>&1

echo "[$TIMESTAMP] Saved to $TARGET_DIR" >> "$LOG_FILE"

# Delete backups older than 7 days
find "$HOST_BACKUP_DIR" -maxdepth 1 -type d -mtime +7 -exec rm -rf {} + >> "$LOG_FILE" 2>&1

echo "[$TIMESTAMP] Cleanup done." >> "$LOG_FILE"
echo "---" >> "$LOG_FILE"
```

**Make it executable and schedule it:**

```bash
chmod +x ~/auto_backup.sh
crontab -e
```

Runs at 1am, 10am, 12pm, 5pm, 8pm, and 11pm:

```
0 1,10,12,17,20,23 * * * /bin/bash ~/auto_backup.sh
```

> [!WARNING] 
> **Fixed a cron syntax bug**
> The original had a trailing comma after `23` (`0 1,10,12,17,20,23, * * *`), which is invalid cron syntax and would either fail to schedule or behave unpredictably depending on your cron implementation. It's removed above. The English description in the earlier draft ("6am, 12pm, 6pm, 8pm, 11pm") also didn't match the actual field values — the times listed here (1am/10am/12pm/5pm/8pm/11pm) reflect what the cron expression actually runs.

### Automated backup — Scenario B, external drive (Fish)

Use this for a manual or scheduled external-drive backup on the production machine specifically.

```fish
#!/usr/bin/env fish

set DATE (date +%Y%m%d_%H%M%S)
set CONTAINER_BACKUP_DIR "/home/frappe/frappe-bench/sites/frontend/private/backups"
set LOCAL_STORE "/mnt/external_backup_drive/erpnext_backups"

mkdir -p $LOCAL_STORE/$DATE

# Trigger backup
docker compose --project-name erpnext -f ~/gitops/compose.production.yaml exec -T backend \
  bench --site frontend backup --with-files

# Extract to host
docker cp (docker compose --project-name erpnext -f ~/gitops/compose.production.yaml ps -q backend):$CONTAINER_BACKUP_DIR $LOCAL_STORE/$DATE/

# Retain 30 days
find $LOCAL_STORE/ -type d -mtime +30 -exec rm -rf {} \;
```

```bash
chmod +x ~/gitops/backup_erpnext.fish
```

### Restore a full backup

```bash
# Copy backup files into the container
docker cp 20260413_212102-frontend-database.sql.gz \
  erpnext-backend-1:/home/frappe/frappe-bench/sites/database.sql.gz
docker cp 20260413_212102-frontend-files.tar \
  erpnext-backend-1:/home/frappe/frappe-bench/sites/public_files.tar
docker cp 20260413_212102-frontend-private-files.tar \
  erpnext-backend-1:/home/frappe/frappe-bench/sites/private_files.tar

# Run the restore
docker compose --project-name erpnext exec backend \
  bench --site frontend restore \
  /home/frappe/frappe-bench/sites/database.sql.gz \
  --with-public-files /home/frappe/frappe-bench/sites/public_files.tar \
  --with-private-files /home/frappe/frappe-bench/sites/private_files.tar \
  --force

# Finalize
docker compose --project-name erpnext exec backend bench --site frontend migrate
docker compose --project-name erpnext exec backend bench --site frontend clear-cache
```

---

## Upgrading

> [!NOTE]
> **Always complete a backup before starting — see [Backups](#maintenance--backups) above.**

### 1. Identify your current deployment

```bash
docker compose --project-name erpnext ps
docker compose --project-name erpnext exec backend bench version
docker compose --project-name erpnext exec backend bench list-apps
```

```fish
test -f ~/gitops/compose.local.yaml; and echo "Using Scenario A"
test -f ~/gitops/compose.production.yaml; and echo "Using Scenario B"
```

### 2. Pre-upgrade backup and snapshot

```fish
set -x DB_PASSWORD YourSecurePasswordHere

docker compose --project-name erpnext exec backend \
  bench --site frontend backup --with-files

set BACKUP_DIR (docker volume inspect erpnext_sites --format '{{.Mountpoint}}')/frontend/private/backups
mkdir -p ~/gitops/backups/(date +%Y%m%d_%H%M%S)
sudo cp -r $BACKUP_DIR/* ~/gitops/backups/(date +%Y%m%d_%H%M%S)/
```

Record the current state for reference during rollback:

```fish
set CUSTOM_TAG_BEFORE (grep "CUSTOM_TAG" ~/gitops/local_erpnext.env | cut -d= -f2)

echo "Pre-upgrade snapshot — "(date -u +%Y-%m-%dT%H:%M:%SZ) > ~/gitops/pre_upgrade_snapshot.txt
echo "Previous CUSTOM_TAG: $CUSTOM_TAG_BEFORE" >> ~/gitops/pre_upgrade_snapshot.txt
docker compose --project-name erpnext exec backend bench version >> ~/gitops/pre_upgrade_snapshot.txt
docker compose --project-name erpnext exec backend bench --site frontend list-apps >> ~/gitops/pre_upgrade_snapshot.txt

cat ~/gitops/pre_upgrade_snapshot.txt
```

> [!WARNING] 
> Fixed a heredoc bug
> An earlier draft wrote this snapshot using `cat > file << 'SNAPSHOT'` with a *quoted* delimiter — that tells Bash to treat everything inside literally, so `$(...)` command substitutions were never evaluated and the file would've ended up containing the literal text `$(docker compose ...)` instead of actual version info. The version above uses direct command output redirection instead, so it actually captures real data.

### 3. Update the version and app manifest

```fish
set NEW_VERSION "v16.27.0"
sed -i "s/CUSTOM_TAG=.*/CUSTOM_TAG=$NEW_VERSION/" ~/gitops/local_erpnext.env   # or production_erpnext.env
grep "CUSTOM_TAG" ~/gitops/local_erpnext.env
```

Update `apps.json` branches to match your target version (see [Building the Custom Image](./installation.md#building-the-custom-image)), then rebuild:

```bash
cd ~/frappe_docker

docker build \
  --no-cache \
  --build-arg=FRAPPE_PATH=https://github.com/frappe/frappe \
  --build-arg=FRAPPE_BRANCH=version-16 \
  --secret id=apps_json,src=apps.json \
  --tag riyann00b/erpnext:16.27.0 \
  --file images/layered/Containerfile .
```

### 4. Regenerate the Compose file and redeploy

Re-run the same `docker compose ... config >` command from [Scenario A step 2](./installation.md#2-generate-the-compose-file-and-deploy) or [Scenario B step 4](./installation.md#4-generate-the-compose-file-and-deploy) against the updated `.env`, then:

```bash
docker compose --project-name erpnext -f ~/gitops/compose.local.yaml down
docker compose --project-name erpnext -f ~/gitops/compose.local.yaml up -d --force-recreate
```

### 5. Run migrations

If `MIGRATE_SITES=true` and `compose.migrator.yaml` are active (Scenario B), this happens automatically. Otherwise, run manually after waiting ~30–60 seconds for containers to stabilize:

```bash
docker compose --project-name erpnext exec backend bench --site frontend migrate
docker compose --project-name erpnext exec backend bench --site frontend clear-cache
```

### 6. Verify

```bash
docker compose --project-name erpnext exec backend bench version
docker compose --project-name erpnext exec backend bench --site frontend list-apps
```

Log in as `Administrator` at `http://localhost:8080` (Scenario A) or `https://erp.motitaka.com` (Scenario B) to confirm the UI loads correctly.

### 7. Rollback (if the upgrade fails)

```bash
docker compose --project-name erpnext down

# CAUTION: destroys current data — only run if restoring from backup
docker volume rm erpnext_sites
docker volume rm erpnext_db-data

docker compose --project-name erpnext up -d

docker compose --project-name erpnext exec -T backend \
  bench --site frontend restore \
  /home/frappe/frappe-bench/sites/frontend/private/backups/<backup_file>.sql.gz \
  --db-root-password YourSecurePasswordHere
```

> [!NOTE]
> The volume is `erpnext_db-data`, not `erpnext_mariadb-vol` — that name doesn't exist. `frappe_docker`'s `overrides/compose.mariadb.yaml` defines the MariaDB volume as `db-data`, which becomes `erpnext_db-data` once prefixed by `--project-name erpnext`.

### Automated upgrade script

```fish
#!/usr/bin/env fish

# Usage: ./upgrade_erpnext.fish <new-version> <local|production>
# Example: ./upgrade_erpnext.fish v16.27.0 local

set NEW_VERSION $argv[1]
set SCENARIO $argv[2]

if test -z "$NEW_VERSION" -o -z "$SCENARIO"
    echo "Usage: $argv[0] <new-version> <local|production>"
    exit 1
end

if test "$SCENARIO" != "local" -a "$SCENARIO" != "production"
    echo "Invalid scenario. Use 'local' or 'production'"
    exit 1
end

set PROJECT_NAME "erpnext"
set COMPOSE_FILE ~/gitops/compose.$SCENARIO.yaml
set ENV_FILE ~/gitops/{$SCENARIO}_erpnext.env
set FRAPPE_DOCKER ~/frappe_docker

set CURRENT_TAG (grep "CUSTOM_TAG" $ENV_FILE | cut -d= -f2)
echo "Current version: $CURRENT_TAG"
echo "Target version:  $NEW_VERSION"
echo "Scenario:        $SCENARIO"
read -P "Proceed with upgrade? [y/N] " confirm
if test "$confirm" != "y"
    echo "Aborted."
    exit 1
end

echo "🚀 Starting ERPNext upgrade to $NEW_VERSION"

echo "📦 Step 1: Backup"
docker compose --project-name $PROJECT_NAME exec backend bench --site frontend backup --with-files

echo "📝 Step 2: Updating CUSTOM_TAG"
sed -i "s/CUSTOM_TAG=.*/CUSTOM_TAG=$NEW_VERSION/" $ENV_FILE

echo "🏗️  Step 3: Building image"
cd $FRAPPE_DOCKER
docker build \
  --no-cache \
  --build-arg=FRAPPE_PATH=https://github.com/frappe/frappe \
  --build-arg=FRAPPE_BRANCH=version-16 \
  --secret id=apps_json,src=apps.json \
  --tag riyann00b/erpnext:$NEW_VERSION \
  --file images/layered/Containerfile .

if test $status -ne 0
    echo "❌ Image build failed"
    exit 1
end

echo "📋 Step 4: Regenerating compose file"
cd $FRAPPE_DOCKER
switch $SCENARIO
    case "local"
        docker compose --env-file $ENV_FILE \
          -f compose.yaml -f overrides/compose.mariadb.yaml \
          -f overrides/compose.redis.yaml -f overrides/compose.noproxy.yaml \
          config > $COMPOSE_FILE
    case "production"
        docker compose --env-file $ENV_FILE \
          -f compose.yaml -f overrides/compose.mariadb.yaml \
          -f overrides/compose.redis.yaml -f overrides/compose.noproxy.yaml \
          -f ~/gitops/compose.tunnel.yaml -f overrides/compose.migrator.yaml \
          config > $COMPOSE_FILE
end

echo "🐳 Step 5: Restarting containers"
docker compose --project-name $PROJECT_NAME -f $COMPOSE_FILE up -d --force-recreate

echo "⏳ Step 6: Waiting for services to stabilize"
sleep 30

echo "🔄 Step 7: Running migrations"
docker compose --project-name $PROJECT_NAME exec backend bench --site frontend migrate
if test $status -ne 0
    echo "❌ Migration failed — see Troubleshooting"
    exit 1
end
docker compose --project-name $PROJECT_NAME exec backend bench --site frontend clear-cache

echo "🧹 Step 8: Pruning old images"
docker image prune -f

echo "✅ Step 9: Verifying"
docker compose --project-name $PROJECT_NAME exec backend bench version

echo "✨ Upgrade to $NEW_VERSION complete."
if test "$SCENARIO" = "local"
    echo "Access: http://localhost:8080"
else
    echo "Access: https://erp.motitaka.com"
end
```

```bash
chmod +x ~/gitops/upgrade_erpnext.fish

~/gitops/upgrade_erpnext.fish v16.27.0 local        # or: production
```

---

