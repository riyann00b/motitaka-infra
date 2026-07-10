# ERPNext v16 Deployment & Operations Guide

This guide covers building, deploying, securing, and maintaining a custom ERPNext v16 environment on **Fedora Linux 44** using **Docker Compose**, the **Fish shell**, and the **Zed editor**.

Two deployment paths are documented:

| Scenario | Description | Access |
|---|---|---|
| **A — Local / LAN** | No reverse proxy, no SSL, no domain. Runs on the host's local IP. | `http://<host-ip>:8080` |
| **B — Production (Cloudflare)** | Remote access via Cloudflare Tunnel with Full (Strict) SSL, no inbound ports exposed. | `https://erp.motitaka.com` |

> [!NOTE]
> Steps common to both scenarios (host setup, image build) are covered once in [Prerequisites](#prerequisites) and [Building the Custom Image](./docs/installation.md#building-the-custom-image). Scenario-specific steps live under their own sections.

> [!WARNING] 
> **Shell Compatibility**
> All automated scripts and loops in this guide are written for the **Fish shell**, except where explicitly marked Bash (the cron backup script is Bash deliberately — see [Automated Host Backup](#automated-host-backup-cron--bash)). If you're using Bash or Zsh elsewhere, adapt syntax like `if test ... end` to `if [ ... ]; then ... fi`.

## Documentation

This README covers concepts, architecture, and prerequisites. Everything else lives under [`docs/`](./docs):

| Doc | Covers |
|---|---|
| [`docs/installation.md`](./docs/installation.md) | Building the custom image, Scenario A (Local/LAN), Scenario B (Cloudflare Tunnel) |
| [`docs/configuration.md`](./docs/configuration.md) | Environment variable reference, Compose override files |
| [`docs/upgrading.md`](./docs/upgrading.md) | Backups, restore, and the full upgrade procedure |
| [`docs/troubleshooting.md`](./docs/troubleshooting.md) | Common errors and fixes, FAQ |
| [`docs/command-reference.md`](./docs/command-reference.md) | Day-to-day command cheat sheet, Best Practices |

**New here?** Read this README top to bottom first, then go to `docs/installation.md`.

---

## Concepts to Understand

Two things are unique to running Frappe/ERPNext under Docker, and misunderstanding either one causes most of the errors in this guide's Troubleshooting section.

**What is Bench?**
Bench is the command-line utility that installs, updates, and manages Frappe/ERPNext apps and sites. In Docker, you run Bench commands *inside* the `backend` container via `docker compose exec backend bench ...`.

**Docker Immutability (critical)**
Never use `docker exec` to run `bench get-app` or `bench build` inside a running container. **Containers are immutable.** Anything installed at runtime is lost on the next restart, and a runtime `bench build` detaches your compiled UI assets from the image's `assets.json` manifest, breaking the frontend. **All custom apps must be defined in `apps.json` and baked into the image during `docker build`.**

> [!CAUTION] 
> Forbidden inside the backend container
> | Command | Why it breaks things | Do this instead |
> |---|---|---|
> | `bench get-app <app>` | Deleted on next container restart | Add to `apps.json`, rebuild the image |
> | `bench build` | Detaches UI assets from the image's read-only layer, causing a blank white screen | Rely on the assets already compiled into your custom image |
> | `bench update` | Built for traditional VM installs; will crash the container's Python environment | Change `CUSTOM_TAG` in `.env`, rebuild, then `bench migrate` |

---

## Architecture

### Scenario A — Local / LAN
No reverse proxy sits in front of the stack; the `frontend` container (an Nginx reverse proxy serving static assets and routing dynamic requests) is published directly to the host.

```mermaid
graph TD
    subgraph LAN_Network [LAN Host]
        Frontend[Frontend: Nginx<br>Port 8080]
        Backend[Backend: Gunicorn<br>Port 8000]
        Websocket[Websocket: Socket.io<br>Port 9000]
        DB[(MariaDB<br>Port 3306)]
        RedisCache[Redis Cache]
        RedisQueue[Redis Queue]
    end

    User[User Browser<br>HTTP only] -->|Port 8080| Frontend
    Frontend -->|Proxy| Backend
    Frontend -->|Real-time| Websocket
    Backend -->|Queries| DB
    Backend -->|Cache| RedisCache
    Backend -->|Jobs| RedisQueue
```

### Scenario B — Production (Cloudflare Tunnel)
The host makes an **outbound-only** connection to Cloudflare's edge, avoiding port forwarding, CGNAT problems, and dynamic DNS entirely.

```mermaid
graph TD
    User[User / Manager Browser<br>Remote Access] -->|HTTPS| CF[Cloudflare Edge<br>erp.motitaka.com<br>Full Strict SSL]
    CF -->|Outbound Tunnel| CT[cloudflare-tunnel container]

    subgraph Shop_PC [Local Shop PC]
        CT -->|Internal Docker network| Frontend[Frontend: Nginx<br>Port 8080]
        Frontend -->|Proxy| Backend[Backend: Gunicorn]
        Frontend -->|Real-time| Websocket[Websocket: Socket.io]
        Backend -->|Queries| DB[(MariaDB<br>Port 3306)]
        Backend -->|Cache| RedisCache[Redis Cache]
        Backend -->|Jobs| RedisQueue[Redis Queue]
    end

    POS[Local POS Browser] -->|Direct, no internet needed| Frontend
```

---

## Prerequisites

### Technical Specifications

| Item | Value |
|---|---|
| Host OS | Fedora Linux 44 (Workstation Edition) |
| Shell | Fish |
| Editor | Zed (`zed`) |
| Frappe site name | `frontend` |
| Custom image | `riyann00b/erpnext:16.26.2` |

### Install Docker on Fedora 44

Fedora 44 uses `dnf5` by default.

```bash
# Add the official Docker repository
sudo dnf config-manager addrepo --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo

# Install Docker Engine, CLI, Buildx, and the Compose plugin
sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin git openssl

# Enable and start the daemon
sudo systemctl enable --now docker

# Add your user to the docker group so you don't need sudo
sudo usermod -aG docker $USER
```

Apply the new group membership without logging out:

```fish
sg docker -c "fish"
```

---

## Project Layout

Create a GitOps directory to hold environment files and generated Compose configs. This separates your configuration from the upstream `frappe_docker` code, so pulling upstream changes never overwrites your setup.

```text
~/gitops/                        # Your environment — keep this in version control
├── local_erpnext.env            # Scenario A environment variables
├── production_erpnext.env       # Scenario B environment variables
├── compose.tunnel.yaml          # Scenario B: Cloudflare Tunnel service
├── compose.local.yaml           # Generated: Scenario A compose file
├── compose.production.yaml      # Generated: Scenario B compose file
├── backup_erpnext.fish          # Scenario B: manual/external-drive backup script
├── upgrade_erpnext.fish         # Automated upgrade script
└── backups/                     # Local backup archives

~/frappe_docker/                 # Upstream source — do not edit directly
└── apps.json                    # Custom app manifest for image builds
```

```bash
mkdir -p ~/gitops
cd ~/gitops
git clone https://github.com/frappe/frappe_docker.git ~/frappe_docker
```

---

