#!/usr/bin/env fish

# Usage: ./upgrade_erpnext.fish <new-version> <local|production>
# Example: ./upgrade_erpnext.fish v16.27.0 local
# See ../docs/upgrading.md for the full manual walkthrough this automates.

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
    echo "❌ Migration failed — see ../docs/troubleshooting.md"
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
