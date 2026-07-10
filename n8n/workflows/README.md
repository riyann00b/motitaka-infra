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