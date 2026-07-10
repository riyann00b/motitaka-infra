#!/usr/bin/env fish

# Manual/scheduled backup to an external drive — Scenario B (production).
# See ../docs/upgrading.md for context.

set DATE (date +%Y%m%d_%H%M%S)
set CONTAINER_BACKUP_DIR "/home/frappe/frappe-bench/sites/frontend/private/backups"
set LOCAL_STORE "/mnt/external_backup_drive/erpnext_backups"   # Edit to your actual mount path

mkdir -p $LOCAL_STORE/$DATE

# Trigger backup
docker compose --project-name erpnext -f ~/gitops/compose.production.yaml exec -T backend \
  bench --site frontend backup --with-files

# Extract to host
docker cp (docker compose --project-name erpnext -f ~/gitops/compose.production.yaml ps -q backend):$CONTAINER_BACKUP_DIR $LOCAL_STORE/$DATE/

# Retain 30 days
find $LOCAL_STORE/ -type d -mtime +30 -exec rm -rf {} \;
