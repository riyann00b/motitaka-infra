# n8n Automation Engine (Queue Mode)

This directory contains the production-grade, highly scalable deployment of n8n utilized by Moti Taka. It operates in **Queue Mode** with dedicated workers and secure execution runner sandboxes to handle heavy integration loads.

```mermaid
graph TD
    %% Entry Webhooks
    ERPNext[ERPNext Webhooks] -->|HTTP POST| N8N_Main[n8n Main Engine:5678]
    
    %% Main Queue Mechanics
    N8N_Main -->|Task Queue| Redis[(Redis Queue)]
    Redis -->|Distribute Tasks| Worker[n8n Worker]
    
    %% Runners & Execution
    N8N_Main <-->|Isolated Execution| Runner_Main[n8n Task Runner]
    Worker <-->|Isolated Execution| Runner_Worker[n8n-worker Task Runner]
    
    %% Storage
    N8N_Main -->|Persist Metadata| Postgres[(PostgreSQL DB)]
    Worker --> Postgres
    
    %% Integrations
    Worker -->|Fetch PDF| Gotenberg[Gotenberg Service:3000]
    Worker -->|Send Payload| Evolution[Evolution API WhatsApp]
```

---

## 🏗️ Architectural Overview

To ensure high uptime and stability, this configuration is broken into specialized, decoupled components:

1. **`n8n` (Main):** Serves the UI, handles manual executions, webhook endpoints, and API requests.
2. **`n8n-worker`:** Dedicated daemon that consumes background queue executions distributed through Redis.
3. **`n8n-runner` / `n8n-worker-runner`:** Task-runner sidecars implementing secure JavaScript and Python execution contexts.
4. **`postgres` / `redis`:** PostgreSQL serves as the persistent state database; Redis coordinates execution queues.

---

## 🛠️ Deployment Instructions

### 1. Configure the Environment
Ensure your networking dependencies are established. The service links directly to `frappe_docker_default`, `shared_network`, and `erpnext_default`.

Create your local `.env` configuration file:
```bash
cd compose
cp .env.example .env
```

Open the `.env` file and generate cryptographically secure strings for key values (such as `ENCRYPTION_KEY` and `RUNNERS_AUTH_TOKEN`).

### 2. Verify Database Initializer Script
Make sure the `init-data.sh` script is executable:
```bash
chmod +x init-data.sh
```

### 3. Deploy the Stack
Spin up all services in background mode:
```bash
docker compose up -d
```

Check the status of your services:
```bash
docker compose ps
```

---

## 📂 Included Core Workflows

The `workflows/` directory contains complete blueprints used to automate store tasks:

* **WhatsApp Invoice Dispatcher (`erpnext-invoice-whatsapp-sender.json`):** Listens to POS/Sales Invoice creation webhooks in ERPNext, downloads the dynamically generated invoice PDF, and routes it directly to the customer's WhatsApp number.
* **EOD Gross Profit Reports (`erpnext-pos-gross-profit-whatsapp.json`):** Triggers upon POS closing entries. It extracts sales totals, runs complex item-by-item profit calculations via ERPNext endpoints, compiles an aesthetic dashboard via Gotenberg's HTML-to-PDF conversion engine, and sends an Executive EOD summary PDF directly to store management.

---

## 🔧 Maintenance and Logs

* **Viewing Engine Logs:**
  ```bash
  docker compose logs -f n8n
  ```

* **Viewing Worker Processing Logs:**
  ```bash
  docker compose logs -f n8n-worker
  ```

* **Scale Workers Up:**
  If task queues begin backing up, scale processing workers independently:

```bash
docker compose up -d --scale n8n-worker=2
```

---

### 2. Database Initialization: `n8n/compose/init-data.sh`

This script configures a dedicated non-root user within PostgreSQL for n8n's engine to utilize, keeping root permissions restricted.

```bash
#!/bin/bash
set -e;

if [ -n "${POSTGRES_NON_ROOT_USER:-}" ] && [ -n "${POSTGRES_NON_ROOT_PASSWORD:-}" ]; then
	psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
		CREATE USER ${POSTGRES_NON_ROOT_USER} WITH PASSWORD '${POSTGRES_NON_ROOT_PASSWORD}';
		GRANT ALL PRIVILEGES ON DATABASE ${POSTGRES_DB} TO ${POSTGRES_NON_ROOT_USER};
		GRANT CREATE ON SCHEMA public TO ${POSTGRES_NON_ROOT_USER};
	EOSQL
else
	echo "SETUP INFO: No PostgreSQL non-root environment variables defined."
fi
```

---

### 3. Environment Template: `n8n/compose/.env.example`

A template mapping every value expected by `compose.yaml`.

```env
# ==============================================================================
# n8n System Configuration
# ==============================================================================

# Target version tag of the n8n application
N8N_VERSION=1.35.0

# Cryptographically secure encryption key (used to encrypt credentials in DB)
# Tip: Generate with `openssl rand -hex 24`
ENCRYPTION_KEY=your-secure-encryption-key-here

# Shared authentication secret between n8n engines and task execution runners
# Tip: Generate with `openssl rand -hex 24`
RUNNERS_AUTH_TOKEN=your-runners-auth-token-here

# ==============================================================================
# PostgreSQL Database Setup
# ==============================================================================

# Root database credentials
POSTGRES_USER=postgres_root_admin
POSTGRES_PASSWORD=secure_root_password_here
POSTGRES_DB=n8n_database

# Non-root application credentials (used by n8n service containers)
POSTGRES_NON_ROOT_USER=n8n_app_user
POSTGRES_NON_ROOT_PASSWORD=secure_app_password_here
```

---

### 4. Workflow Directory Documentation: `n8n/workflows/README.md`

Guidelines for users importing or maintaining these exported JSON blueprints.

# Automated Store Blueprints

This subdirectory hosts the production integration logic exported directly from our n8n system.

> [!WARNING]
> Workflow exports can occasionally capture credential metadata block headers. Prior to committing any additions here, always check the files to ensure that system secrets, custom passwords, and token hashes have been fully sanitized.

---

## 🏷️ Naming Convention

Follow a standard domain-focused structure to organize workflows clearly:

`[system]-[domain]-[purpose].json`

**Examples:**
* `erpnext-invoice-whatsapp-sender.json`
* `erpnext-pos-gross-profit-whatsapp.json`

---

## 📥 How to Import These Blueprints

1. Open your self-hosted **n8n Dashboard**.
2. Click **Add Workflow** on the top-right.
3. Click the three dots (options menu) on the top-right of your workflow canvas, then select **Import from File**.
4. Select the corresponding `.json` blueprint from this directory.
5. **Update Connections:** Re-link your specific instances of the **ERPNext API**, **Gotenberg API**, and **Evolution API** to the newly populated nodes.

---

### 5. Standardized JSON Workflows

To populate your repository with your two active JSON flows, save the exact payload strings you provided into these dedicated files:

* **File 1:** Save your `New-Invoice.json` content inside `n8n/workflows/erpnext-invoice-whatsapp-sender.json`.
* **File 2:** Save your `Profits v5.json` content inside `n8n/workflows/erpnext-pos-gross-profit-whatsapp.json`.