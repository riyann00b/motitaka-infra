# Gotenberg PDF Utility

[Gotenberg](https://gotenberg.dev/) is a lightweight, stateless HTTP API written in Go for converting various document formats (HTML, Markdown, Office documents) into high-quality PDF files.

Deploying Gotenberg as a standalone service inside this infrastructure repository allows you to handle intensive PDF generation tasks decoupled from ERPNext or n8n runner processes.

```mermaid
graph TD
    Client[n8n / ERPNext / Client App] -->|HTTP POST| Gotenberg[Gotenberg Service:3000]
    subgraph Gotenberg Engines
        Gotenberg --> Chromium[Headless Chromium]
        Gotenberg --> LibreOffice[LibreOffice Engine]
        Gotenberg --> PDFEngines[PDF Manipulation Engines]
    end
```

---

## ⚙️ Configuration Variables

The service uses values from your `.env` file to customize container behavior. 

Copy `compose/.env.example` to `compose/.env` and adjust as needed:

| Variable                   | Default Value | Description                                                       |
| :------------------------- | :------------ | :---------------------------------------------------------------- |
| `GOTENBERG_PORT`           | `3030`        | The host port through which you can access the API externally     |
| `GOTENBERG_TIMEOUT`        | `60s`         | Maximum execution limit for rendering operations                  |
| `CHROMIUM_MAX_CONCURRENCY` | `4`           | Maximum concurrent browser instances allocated for PDF generation |

---

## 🚀 Deployment

### 1. Initialize Configuration
```bash
cd gotenberg
cp compose/.env.example compose/.env
```

### 2. Verify External Networks
Ensure that the networks used for cross-container communication exist on your host:
```bash
docker network ls | grep -E "shared_network|frappe_docker_default"
```

### 3. Start the Container
```bash
docker compose -f compose/compose.yaml up -d
```

### 4. Check Health Status
Verify the service is running and healthy:
```bash
curl http://localhost:3030/health
```
*(Expected response: `{"status":"up"}` or similar JSON representation.)*

---

## 🔗 Cross-Service Integrations

Because Gotenberg joins both your `shared_network` and `frappe_docker_default` networks, other containers can reach the API directly without traversing the public internet.

### Connection Strings

* **From `n8n` (on `shared_network`):**
  ```text
  http://gotenberg:3000
  ```
* **From `ERPNext` (on `frappe_docker_default`):**
  ```text
  http://gotenberg:3000
  ```

---

## 🧪 Quick Test Scenarios

Below are common conversion examples to verify your installation.

### Scenario A: Convert a Public URL to PDF (Chromium)
Use the Chromium rendering engine to print any live website to a PDF file:

```bash
curl \
  --request POST http://localhost:3030/forms/chromium/convert/url \
  --form url=https://gotenberg.dev/ \
  -o gotenberg_homepage.pdf
```

### Scenario B: Convert an Office Document (LibreOffice)
Upload a word processor, spreadsheet, or presentation file to convert it instantly to PDF format:

```bash
curl \
  --request POST http://localhost:3030/forms/libreoffice/convert \
  --form files=@my_invoice.docx \
  -o generated_invoice.pdf
```

---

## ⚠️ Infrastructure Best Practices

> [!WARNING]
> Gotenberg does not natively enforce authorization or authentication by default. 
> 
> * **Keep it Firewalled:** Avoid exposing port `3030` directly to the public internet. Keep it accessible only to your secure internal Docker networks.
> * **API Key Layer (Optional):** If exposing it externally is necessary, route it through an API gateway, reverse proxy, or secure Cloudflare Tunnel with Access rules enabled.