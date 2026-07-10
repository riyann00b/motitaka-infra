# Secrets Management

## Rule

**Nothing real gets committed.** Every `.env`, Cloudflare Tunnel token, database password, and API key stays local, on the host machine only. This repo contains templates (`.env.example`) — never filled-in values.

## What's git-ignored

See [`.gitignore`](../.gitignore). At minimum:

- `*.env` (every service's real environment file)
- `compose.tunnel.yaml` (contains the Cloudflare Tunnel token — commit `compose.tunnel.yaml.example` instead)
- `apps.json` (may reference private repo tokens — commit `apps.json.example` instead)
- Anything under `backups/`
- `*.sql.gz`, `*.tar` (database/file backups)

## Before every commit

```bash
git status
git diff --cached | grep -iE "password|token|secret|api[_-]?key"
```

If that grep returns anything from a real config file (not a `.example` template), stop and unstage it.

## If a secret is ever committed by accident

1. Rotate the credential immediately — assume it's compromised the moment it hits a public branch, even if you delete the commit afterward.
2. Remove it from history with `git filter-repo` or BFG Repo-Cleaner (a plain revert commit is not enough — the value stays in Git history).
3. Force-push the cleaned history, and have any collaborators re-clone.

## Local secrets setup

Each service's `.env.example` documents exactly which variables it needs. Copy it, fill in real values, and never `git add` the result:

```bash
cd erpnext/compose
cp local_erpnext.env.example local_erpnext.env
# edit local_erpnext.env with real values — this file is git-ignored
```
