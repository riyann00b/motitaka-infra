# Temporary External Access with ngrok

This document guide covers how to set up public internet access to your local ERPNext instance using **ngrok**. 

This is an alternative ingress path designed for testing or early-stage development before you have acquired a dedicated domain name and configured a more permanent solution like a Cloudflare Tunnel.

```mermaid
graph LR
    User[Web Browser] -->|Public URL| Ngrok[ngrok Edge]
    Ngrok -->|Secure Tunnel| LocalNgrok[ngrok Container]
    LocalNgrok -->|Docker Network| Frontend[erpnext-frontend-1:8080]
```

---

## 🛠️ Prerequisites

Before starting the tunnel, ensure you have completed the following steps:

1. **ngrok Account:** Sign up for a free account at [ngrok.com](https://ngrok.com/).
2. **Auth Token:** Retrieve your personalized tunnel authtoken from your ngrok dashboard.
3. **Static Domain (Optional but Recommended):** Claim a free static domain (e.g., `your-name.ngrok-free.dev`) from the ngrok dashboard so your URL does not change every time you restart the container.

---

## ⚙️ Configuration

To run this stack, you need to provide your ngrok credentials via environment variables.

### Environment Variables

Add the following variable to your environment file (`.env` or `local_erpnext.env`):

| Variable Name | Description | Example / Value |
| :--- | :--- | :--- |
| `NGROK_AUTHTOKEN` | Your unique ngrok authentication token | `2abc...XYZ` |

> [!IMPORTANT]
> Never commit your raw `NGROK_AUTHTOKEN` to git. Ensure it is only defined in your local, git-ignored `.env` files.

---

## 🚀 Deployment

The ngrok configuration runs as an independent overlay service. To start the service alongside your existing ERPNext containers:

### 1. Verify Networks
Ensure the external Docker networks referenced in the compose file exist on your host:
```bash
docker network ls | grep -E "frappe_docker_default|shared_network"
```

### 2. Start the Service
Run the following command from your `erpnext/` root folder:

```bash
docker compose -f compose/compose.ngrok.yaml up -d
```

### 3. Verify Connection
To view the live status of your tunnel or debug errors, inspect the container logs:

```bash
docker logs -f ngrok
```

Alternatively, navigate to `http://localhost:4040` on your host machine to access the local ngrok web inspection dashboard.

---

## 🛑 Stopping the Tunnel

To close the tunnel and disconnect your instance from the public internet, run:

```bash
docker compose -f compose/compose.ngrok.yaml down
```

---

## ⚠️ Security Notice

> [!WARNING]
> Using ngrok exposes your local ERPNext interface to the public web. 
> 
> * **Change Default Credentials:** Ensure you have changed the Administrator password for ERPNext immediately after installation.
> * **Turn off when not in use:** Do not leave the ngrok tunnel running indefinitely in production-like environments unless you have implemented external authentication or IP restrictions.