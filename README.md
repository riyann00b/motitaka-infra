# motitaka-infra

Self-hosted, Docker-centric infrastructure setup for **Moti Taka** — a women's retail clothing business. This repository documents, version-controls, and orchestrates the entire operational software stack.

Each microservice is self-contained under its own workspace directory featuring isolated `compose.yaml` specifications, environment variable templates (`.env.example`), and service-specific instructions. This modular setup allows you to clone the entire repository or cherry-pick individual components as needed.

---

## 📦 Services Catalog

Our active and planned services are indexed below:

| Service Directory | Purpose | Primary Technologies | Status |
| :--- | :--- | :--- | :--- |
| [`erpnext/`](./erpnext) | Inventory tracking, Billing, GST compliance, Core ERP | Frappe, MariaDB, Redis | **Active** (with ngrok/Tunnel) |
| [`n8n/`](./n8n) | High-scale, queue-mode automation coordinator | Node.js, Postgres, Redis | **Active** (Worker & Runner) |
| [`gotenberg/`](./gotenberg) | Shared PDF generation, rendering engine (Office/HTML) | Go, Headless Chromium, LibreOffice | **Active** (Microservice) |
| [`evolution-api/`](./evolution-api) | Secure WhatsApp gateway & instance management portal | Node.js, Baileys, Postgres, Redis | **Active** (API & Dashboard) |
| [`postiz/`](./postiz) | Social media content compiler and publishing engine | NestJS, PostgreSQL, Redis | 🚧 *Planned / Placeholder* |
| [`apify-scraper/`](./apify-scraper) | Competitor pricing extraction and monitoring actors | Apify, Playwright/Puppeteer | 🚧 *Planned / Placeholder* |

---

## 🗺️ Architectural Mapping

For a comprehensive diagram showing how these services connect, link paths via external networks, and handle automated event cycles, please read [`docs/architecture.md`](./docs/architecture.md).

---

## 🚀 Quick Start Guide

Deploying any portion of the infrastructure is standardized. For any service directory (such as `erpnext/`):

1. **Enter Workspace:**
   ```bash
   cd erpnext
   ```

2. **Review Configuration:** Read the service-specific `README.md` to understand database constraints, memory limitations, and dependencies.

3. **Configure Environment:**
   ```bash
   cp compose/.env.example compose/.env
   # Open compose/.env and update security credentials, ports, and keys.
   ```

4. **Deploy Stack:**
   ```bash
   docker compose -f compose/compose.yaml up -d
   ```

---

## 🔒 Secrets Management Policy

> [!IMPORTANT]
> **Strict Security Protocol:** No raw passwords, API tokens, database URIs, or private keys must ever be committed to the repository.
>
> * Check `.gitignore` before submitting commits to confirm that temporary `.env` configurations are isolated.
> * Always write variable definitions back to their parent `.env.example` file with sanitised dummy placeholders to serve as a guide for other deployments.
> * Consult the global [`docs/secrets-management.md`](./docs/secrets-management.md) for standard guidelines.

---

## 📜 License

This infrastructure code is open-source. For terms of distribution and usage, see the [`LICENSE`](./LICENSE) file.