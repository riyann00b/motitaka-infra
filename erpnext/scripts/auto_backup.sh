#!/bin/bash

# Cron-scheduled host backup. Written in Bash deliberately — cron invokes
# scripts through /bin/bash directly, so Fish would need extra plumbing
# for no benefit. See ../docs/upgrading.md for context.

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

# Schedule with: crontab -e
# 0 1,10,12,17,20,23 * * * /bin/bash ~/auto_backup.sh
