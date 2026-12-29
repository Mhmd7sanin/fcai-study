# Deployment Guide — Publish FCAI Study Like webtech.yehia.dev

The reference site (`webtech.yehia.dev`) runs the same architecture this repo now
mirrors: a **static site built into a Docker image, served by nginx**, fronted by a
reverse proxy with HTTPS (Dokploy/Traefik on the server, Cloudflare in front of the
domain). This guide reproduces that for FCAI Study.

## What you need (dependencies)

| Where | Needed | Notes |
|---|---|---|
| Public server (VPS) | Docker Engine + Compose plugin | The only hard requirement. 1–2 GB RAM is enough to build. |
| Domain (optional but recommended) | A subdomain + Cloudflare DNS (free) | Without a domain, friends can still use `http://<server-ip>:8080` |
| Your PC | Nothing extra | Docker Desktop is already installed and verified; Git only |

No database, no environment variables, no secrets — the app is a static export and
all student progress lives in each visitor's own browser (IndexedDB).

## Path A — Like the reference: Dokploy on a VPS + Cloudflare (recommended)

1. **Prepare a VPS** (any provider; Ubuntu 22.04/24.04, ports 22/80/443 open).
2. **Install Dokploy** on it (one script from dokploy.com), open its dashboard.
3. **Create the app:** New Project → Application → connect this GitHub repo
   (`Mhmd7sanin/fcai-study`, branch `main`) → build type **Dockerfile**
   (Dockerfile path `./Dockerfile`).
4. **Domain:** add your subdomain (e.g. `qb.yourdomain.com`), set the container
   port to **3000**, enable **HTTPS** (Let's Encrypt).
5. **Cloudflare:** point the subdomain's DNS `A` record at the server IP and enable
   the proxy (orange cloud). Set Cloudflare SSL mode to **Full (strict)** if Dokploy
   issues a certificate. This matches `webtech.yehia.dev` (Cloudflare in front,
   proxy-safe nginx config inside).
6. **Deploy** from Dokploy, then share the `https://` link with friends.

## Path B — Plain VPS + Docker Compose + Caddy

Simpler, no panel:

1. Install Docker: `curl -fsSL https://get.docker.com | sh`
2. `git clone https://github.com/Mhmd7sanin/fcai-study.git && cd fcai-study`
3. `docker compose up -d --build` — site is live at `http://<server-ip>:8080`
   (verify: `docker compose ps` should show `(healthy)`; `curl localhost:8080` → 200).
4. For HTTPS + a name: point a DNS `A` record at the server, install Caddy
   (`apt install caddy`), and add a site block:
   `qb.yourdomain.com { reverse_proxy localhost:8080 }` — Caddy obtains
   certificates automatically. Reload: `systemctl reload caddy`.

## Day-to-day

- **Update the site:** `git pull && docker compose up -d --build`
  (Dokploy: use its Redeploy button, or enable autodeploy on push).
- **Logs / health:** `docker compose logs -f fcai-study`, `docker compose ps`.
- **Stop/start:** `docker compose down` / `docker compose up -d`.
- There is no server-side data to back up. Students move progress between
  devices with the in-app **Backup & restore** export/import — each friend's
  progress is private to their own browser by design.

## Local verification already done

`docker compose up -d --build` locally → container `(healthy)`, all routes 200,
`/pdfium.wasm` served as `application/wasm`, PDFs cached 1 day, hashed assets
immutable for a year. First build needs internet (npm registry + Google Fonts
are fetched during `next build`, then baked into the static export).
