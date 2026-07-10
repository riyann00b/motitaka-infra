# Shared Cloudflare Tunnel

If a single Cloudflare Tunnel routes to multiple services (ERPNext, n8n, etc.) by hostname, its definition lives here instead of being duplicated per-service.

Currently, `erpnext/compose/compose.tunnel.yaml.example` defines a tunnel scoped to ERPNext only. If you consolidate to one tunnel for the whole stack, move that definition here and add additional public hostname mappings in the Cloudflare dashboard (Zero Trust → Networks → Tunnels → your tunnel → Public Hostname → Add a hostname), each pointing at a different internal service (`frontend:8080`, `n8n:5678`, etc.).

See [`../../docs/network-topology.md`](../../docs/network-topology.md) for the current hostname → service mapping.
