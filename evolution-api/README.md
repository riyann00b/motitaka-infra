# Evolution API & Manager

[Evolution API](https://github.com/evolution-foundation/evolution-api) is an open-source WhatsApp API engine built to facilitate instant messaging integration. It includes a frontend dashboard (Evolution Manager) to orchestrate instances, track metrics, and manage user connections.

```mermaid
graph TD
    User[Web Client] -->|Port 3000| Mgr[Evolution Manager Frontend]
    Mgr -->|Internal Net| Engine[Evolution API Engine:8081]

    n8n[n8n Automation Engine] -->|shared_network| Engine
    ERPNext[ERPNext Instance] -->|frappe_docker_default| Engine

    Engine -->|Cache| Redis[(Redis cache)]
    Engine -->|Metadata| PG[(PostgreSQL db)]
    Engine -->|WebSocket| WA[WhatsApp Servers]
```

---

## 🛠️ Deployment Instructions

### 1. Initialize Settings
Navigate to the compose folder and clone the example environment file:
```bash
cd evolution-api
cp compose/.env.example compose/.env
```

Open `compose/.env` and modify the following credentials before spinning up the system:
* `AUTHENTICATION_API_KEY`: Change this to a secure, private string.
* `POSTGRES_PASSWORD`: Use a strong, non-default database password.
* `DATABASE_CONNECTION_URI`: Ensure the password segment of this URI matches the value defined in `POSTGRES_PASSWORD`.

### 2. Verify External Networks
This utility hooks directly into your global communication channels. Verify that the common docker bridges exist on your host system:
```bash
docker network ls | grep -E "shared_network|frappe_docker_default"
```

### 3. Build & Run
```bash
docker compose -f compose/compose.yaml up -d
```

Confirm that all services are operational:
```bash
docker compose -f compose/compose.yaml ps
```

---

## 🖥️ Accessing the Dashboard

Once deployed, open your web browser and navigate to:

```text
http://localhost:3000
```

1. **API Connection URL:** Use `http://localhost:8081` (from your browser's perspective) or the external domain routing if using proxy configurations.
2. **Access Token:** Input the value defined in your `AUTHENTICATION_API_KEY` configuration.

---

## 🔗 Internal Endpoint Reference

For other containers operating inside the same Docker ecosystem (such as `n8n` or helper scripts), communicate directly through Docker's internal DNS resolution:

* **Internal API Address:** `http://evolution_api:8081`
* **Network Channels:** Linked to both `shared_network` and `frappe_docker_default` to ensure cross-utility packet routing without exposing traffic to public networks.

---

## 🧪 Testing Instance Creation via API

To bypass the dashboard interface and interact directly with the backend, you can execute a test instance initialization via `curl`:

### 1. Create a WhatsApp Instance
```bash
curl --request POST \
  --url http://localhost:8081/instance/create \
  --header 'Content-Type: application/json' \
  --header 'apikey: your_secure_admin_api_key_here' \
  --data '{
    "instanceName": "moti-taka-store",
    "token": "optional_instance_token",
    "qrcode": true
  }'
```

### 2. Retrieve Connection QR Code
After initializing, query the connection endpoint to display the scan terminal:
```bash
curl --request GET \
  --url http://localhost:8081/instance/connect/moti-taka-store \
  --header 'apikey: your_secure_admin_api_key_here'
```
Scan the returned QR Code directly from your primary WhatsApp application to authenticate the session.

---

## ⚠️ Infrastructure Warnings

> [!WARNING]
> Exposing your WhatsApp Engine publicly is a significant security risk.
>
> * **Enforce Strong API Keys:** Ensure `AUTHENTICATION_API_KEY` is not left as default. Unauthorized access to this API key allows third parties to make calls and read incoming database messages.
> * **Postgres Security:** Ensure the Postgres container is not mapped with public-facing host ports, restricting internal database communication entirely to the internal `evolution-net` bridge.
