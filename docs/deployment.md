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

## Path C — Cloudflare Workers Builds (static hosting, no server)

The site is a Next.js **static export** (`web/out/`). Cloudflare serves it with
**Workers Static Assets**; `wrangler.json` points Wrangler at the export. Two
equivalent dashboard configurations — pick whichever matches the Cloudflare
project's current **Root directory** setting.

### Option 1 — Root directory = repository root (matches the existing project)

In the Cloudflare dashboard → Workers & Pages → your project → **Settings → Builds**:

| Setting | Value |
|---|---|
| Root directory | `/` (repo root) |
| Build command | `npm run cf:build` |
| Deploy command | `npx wrangler deploy` |

`cf:build` installs the `web/` dependencies and runs `npm run build` there; the
build's `prebuild` hook syncs `data/` + `subjects/` into `web/public/content`
and generates `web/out`. The root `wrangler.json` uploads `./web/out`.

### Option 2 — Root directory = `web` (cleaner monorepo setup)

| Setting | Value |
|---|---|
| Root directory | `web` |
| Build command | `npm run build` |
| Deploy command | `npx wrangler deploy` |

Cloudflare installs `web/package-lock.json` automatically; `web/wrangler.json`
uploads `./out`.

### Notes

- **Node version:** 22+ required; the build is verified on Node 24 (Cloudflare
  auto-detected `nodejs@24`). If needed set `NODE_VERSION=24` in build env vars.
- **No environment variables or secrets** are required.
- The Worker name is `fcai-study` (the `name` field in `wrangler.json`). If the
  Cloudflare Worker connected to the Git project has a different name, change
  `name` in the `wrangler.json` Cloudflare uses (root or `web/`) to match.
- `web/public/_headers` is published as `_headers` (security headers + asset
  caching). Current export: ~1,385 files / 155 MB, largest asset 22.5 MB — under
  the 25 MiB per-file limit.
- After the first deploy, add a custom domain under **Workers & Pages → your
  Worker → Settings → Domains & Routes**.
- **Local verification:** `cd web && npm run build` then
  `npx wrangler deploy --dry-run` (from repo root or `web/`) — it prints
  `Read N files from the assets directory …/out`.
- **Troubleshooting** `Could not detect a directory containing static files`:
  the Build command was empty, so `web/out` was never generated and root
  `wrangler deploy` had no assets directory. Set the Build command as above;
  the committed `wrangler.json` fixes the assets path.

## Path D — Cloudflare Pages (clean free URL: `fcai-study.pages.dev`)

Workers URLs look like `fcai-study.<account-subdomain>.workers.dev` (the account
subdomain cannot be removed per-Worker). For a static export, **Pages** gives a
clean project-only domain.

Dashboard → **Workers & Pages → Create → Pages → Connect to Git** → this repo:

| Setting | Value |
|---|---|
| Root directory | `web` |
| Framework preset | None |
| Build command | `npm run build` |
| Build output directory | `out` |
| Environment variable | `NODE_VERSION` = `22` (or rely on `web/.nvmrc`) |

Deploy → the site is live at `https://<project-name>.pages.dev` (use
`fcai-study` as the project name; if taken, try `fcai-study-eg`, `fcai-study-app`).
`web/public/_headers` is applied automatically. The same Google-Form report
flow works on the Pages domain. The Workers project can be deleted once Pages
is verified.

A custom domain (`fcai-study.eu.org`, a student-pack `.me`, or a paid
`fcai-study.dev`) is attached in **Pages → Custom domains** (or the Worker
**Domains** tab) after the domain's DNS is in a Cloudflare zone.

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
