# System Architecture

How the services in this repository connect and interact with each other.

---

## 🗺️ Overview and Event Flow

Our stack is deployed on a dedicated local Fedora Linux server at our physical retail store location, using Cloudflare Tunnels for secure ingress and internal Docker networks for secure inter-service communication.

```mermaid
graph TD
    %% Ingress Paths
    User["Store Admin / Client Browser"] -->|HTTPS| CF["Cloudflare Edge (Full Strict)"]
    CF -->|Secure Tunnel| CT["cloudflare-tunnel Container"]
    
    LocalDev["Local / ngrok Testing"] -->|Tunnels Port 8080| NG["ngrok Container"]

    subgraph Host ["Fedora Server"]
        %% Tunnels Routing
        CT -->|erp.motitaka.com| ERP["ERPNext Frontend"]
        CT -->|automation.motitaka.com| N8N_Main["n8n Main Engine"]
        CT -->|whatsapp.motitaka.com| EvoManager["Evolution Manager"]
        
        NG -->|Backup Route| ERP

        %% Shared Networks
        subgraph Networks ["Internal Bridges"]
            frappe_net["frappe_docker_default"]
            shared_net["shared_network"]
        end

        %% Connections
        ERP -->|Webhooks| N8N_Main
        N8N_Main -->|Fetch PDFs| Gotenberg["Gotenberg PDF Utility"]
        N8N_Main -->|Deliver WhatsApp payloads| EvoAPI["Evolution API Engine"]
    end

    %% Final Delivery
    EvoAPI -->|WhatsApp Socket connection| WA["WhatsApp API Servers"]
    WA -.->|Delivered to| ClientPhone["Customer / Admin Phone"]
```

---

## ⚙️ Design Principles

### 1. Unified Ingress Tunnel
Instead of provisioning an independent tunnel container for each individual component, we routing traffic using a single `cloudflare-tunnel` manager. Subdomains (e.g., `erp.motitaka.com` and `automation.motitaka.com`) are split and routed internally to their respective containers. See [`shared/cloudflare-tunnel/`](../shared/cloudflare-tunnel).

### 2. Decoupled, Queue-Driven Automations
Rather than forcing our core ERP to handle memory-heavy operations (such as generating analytical gross profit tables or sending media packets), **n8n** serves as our central async event hub. 

* ERPNext triggers small, lightweight HTTP webhook payloads.
* n8n queues the execution in Redis, processes it in an isolated sandbox worker container, invokes Gotenberg for rendering, and calls Evolution API for customer delivery.

### 3. Dedicated PDF Processing
Converting documents using headless browsers or LibreOffice engines is highly CPU and memory intensive. Gotenberg operates as a stateless utility on our internal `shared_network`, meaning heavy file conversion tasks will not impact the stability of ERPNext or n8n runner processes.

### 4. Direct LAN Fallback for High Availability
ERP billing operations must remain functional at the brick-and-mortar store even during ISP outages. The database is hosted locally, allowing workers to access ERPNext directly via our local network without external roundtrips. See [`erpnext/docs/installation.md`](../erpnext/docs/installation.md) for more details.

---

## 🛠️ Adding a New Service

When integrating a new utility into this repository:

1. **Isolation:** Define the service inside its own directory containing a standalone `compose/compose.yaml` and `.env.example`.
2. **Network Alignment:** If it needs to interact with n8n, Gotenberg, or Evolution API, join it to the external `shared_network` bridge rather than exposing internal host ports.
3. **Ingress:** If external access is required, add a routing hostname mapping inside the global Cloudflare Tunnel configuration rather than exposing public-facing Docker ports.