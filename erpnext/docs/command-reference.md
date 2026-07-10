# Command Reference & Best Practices

## Command Reference

> [!TIP] 
> **Set up an alias first**
> 
> Add this to `~/.config/fish/config.fish` (or `~/.bashrc`) once you've deployed a scenario, so you don't retype the full compose invocation every time. The tables below assume this alias exists.
>
> Scenario A: `alias dc-erp="docker compose --project-name erpnext -f ~/gitops/compose.local.yaml"`
> Scenario B: `alias dc-erp="docker compose --project-name erpnext -f ~/gitops/compose.production.yaml"`

### Stack lifecycle

| Action | Command | Notes |
|---|---|---|
| Start stack (detached) | `dc-erp up -d` | Starts all containers in the background |
| Stop stack (preserve data) | `dc-erp down` | Containers removed; volumes untouched |
| Destroy stack & wipe data | `dc-erp down -v` | 🚨 Deletes containers **and** all databases/site data |
| Apply `.env` changes | `dc-erp up -d --force-recreate` | Recreates containers to pick up new env vars |
| Restart entire stack | `dc-erp restart` | No recreation |
| Restart one service | `dc-erp restart backend frontend` | Useful when a specific service hangs |
| Check stack status | `dc-erp ps` | Container states |
| View running processes | `dc-erp top` | CPU/RAM per process inside containers |

### Logs & monitoring

| Action | Command | Notes |
|---|---|---|
| All logs, live | `dc-erp logs -f` | Every container at once |
| Backend logs, live | `dc-erp logs -f backend` | Python errors, API failures, migrations |
| Frontend logs, live | `dc-erp logs -f frontend` | Nginx routing, SSL, 502/504 errors |
| Recent log history | `dc-erp logs --tail=100 backend` | Last 100 lines, then exits |
| Tunnel status (Scenario B) | `dc-erp logs -f cloudflare-tunnel` | Confirms connection to Cloudflare's edge |

### Bench operations

| Action | Command | Notes |
|---|---|---|
| Run migrations | `dc-erp exec backend bench --site frontend migrate` | Required after every upgrade |
| Clear cache | `dc-erp exec backend bench --site frontend clear-cache` | Fixes stale data / missing UI elements |
| List installed apps | `dc-erp exec backend bench --site frontend list-apps` | |
| Create a new site | `dc-erp exec backend bench new-site <site_name> ...` | Needs DB password + login scope flags |
| Interactive Python shell | `dc-erp exec backend bench --site frontend console` | Frappe framework pre-loaded |
| Run a background job now | `dc-erp exec backend bench --site frontend execute <method>` | Executes a specific Frappe method |
| Check worker health | `dc-erp exec backend bench doctor` | Diagnoses failed jobs / Redis queue state |
| Toggle developer mode | `dc-erp exec backend bench --site frontend set-config developer_mode 1` | `0` to disable |

### Database & backups

| Action | Command | Notes |
|---|---|---|
| Manual backup | `dc-erp exec backend bench --site frontend backup --with-files` | Archives to `sites/frontend/private/backups` |
| Restore | `dc-erp exec backend bench --site frontend restore <path> --db-root-password <pass>` | See [Restore a full backup](#restore-a-full-backup) |
| MariaDB shell | `dc-erp exec db mariadb -u root -p` | Prompts for `.env` password |
| Redis shell | `dc-erp exec redis-cache redis-cli` | Type `monitor` for live cache hits |

### Container access

| Action | Command | Notes |
|---|---|---|
| Bash inside backend | `dc-erp exec backend bash` | Lands in `/home/frappe/frappe-bench` as `frappe` |
| View common site config | `dc-erp exec backend cat sites/common_site_config.json` | Confirms DB/Redis connection strings |
| View site config | `dc-erp exec backend cat sites/frontend/site_config.json` | Site-specific DB name, encryption keys |
| Copy files to host | `docker cp $(dc-erp ps -q backend):/path/in/container ./local_path` | Extract backups or generated PDFs |
| Uninstall an app | `dc-erp exec backend bench --site frontend uninstall-app app_name --yes --no-backup --force` | |

### System cleanup

| Action | Command | Notes |
|---|---|---|
| Find volume paths | `docker volume inspect erpnext_sites` | Physical path on host, usually under `/var/lib/docker/volumes/` |
| Remove dangling images | `docker image prune -f` | Run after every upgrade |
| Remove stopped containers | `docker container prune` | |
| Remove unused volumes | `docker volume prune` | 🚨 Confirm nothing important is "unused" first |
| Remove unused networks | `docker network prune` | |
| Clear build cache | `docker builder prune -a` | Frees significant SSD space after repeated builds |
| Deep clean everything | `docker system prune -a --volumes` | 🚨 **Extreme caution** — wipes all stopped containers, unused images, and unused volumes host-wide |

---

## Best Practices

1. Always back up before upgrading (`bench backup --with-files`).
2. Test upgrades on a staging instance before touching production.
3. Watch `dc-erp logs -f backend` during migrations.
4. Keep `~/gitops` itself backed up — your `.env` and compose files are as critical as the database.
5. Document any manual edits to `common_site_config.json`.
6. Schedule upgrades during low-traffic windows.
7. Run `docker image prune -f` after every upgrade — custom image rebuilds consume SSD space quickly.
8. Confirm custom app branches are compatible with the target ERPNext version before rebuilding — `git ls-remote --heads <repo>` first.
9. Always wait 10–15 seconds after `up -d` on a fresh deployment for the `configurator` container to finish.
10. Never run `bench get-app` or `bench build` at runtime — see [Concepts to Understand](../README.md#concepts-to-understand).

---

## References

- [Official Frappe Docker Docs](https://frappe.github.io/frappe_docker/)
- [Frappe Bench Commands](https://frappeframework.com/docs/v14/user/en/bench/frappe-commands)
- [ERPNext Migration Guide](https://github.com/frappe/erpnext/wiki/Upgrading-to-a-New-Version)
- [Docker Compose Reference](https://docs.docker.com/compose/compose-file/)
