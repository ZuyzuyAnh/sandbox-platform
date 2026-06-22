# Production deployment (AWS Free Tier)

Deploy the full stack on a **single EC2 instance** with Docker Compose: nginx, Next.js frontend, FastAPI backend, PostgreSQL, Redis, and OpenSandbox (Docker-in-Docker for VS Code sandboxes).

VS Code sessions use the **Claude extension in the browser** — no Claude CLI or `ANTHROPIC_AUTH_TOKEN` required.

---

## Architecture

```
Internet → EC2 (t3.micro)
  ├── nginx :80          → frontend :3000, backend :8000
  ├── backend            → postgres, redis, opensandbox:8080
  ├── opensandbox        → Docker socket → VS Code sandboxes
  └── session URLs       → http://<PUBLIC_IP>:<high-port>/proxy/8443/
```

---

## Prerequisites

- AWS account (Free Tier eligible)
- Domain name (optional; you can use the Elastic IP)
- SSH key pair
- Git clone of this repository on the instance

---

## Step 1 — Launch EC2

1. AWS Console → **EC2** → **Launch instance**
2. **Name:** `opensandbox-dashboard`
3. **AMI:** Ubuntu 22.04 LTS (search "Ubuntu" in the AMI catalog)
4. **Instance type:** `t3.large` (8 GiB RAM, 2 vCPU) — minimum for running concurrent sandboxes; `t3.xlarge` recommended for demos with multiple users
5. **Key pair:** create or select one
6. **Storage:** 50 GiB gp3 (role images take ~10 GiB each)
7. **Security group** — create with these inbound rules:

   | Type        | Port range    | Source        | Purpose                    |
   |-------------|---------------|---------------|----------------------------|
   | SSH         | 22            | Your IP       | Administration             |
   | HTTP        | 80            | 0.0.0.0/0     | Dashboard (nginx)          |
   | HTTPS       | 443           | 0.0.0.0/0     | TLS (optional)             |
   | Custom TCP  | 32768–61000   | 0.0.0.0/0     | VS Code session ports      |

8. Launch the instance.
9. **Elastic IP** → Allocate → Associate with the instance. Note the IP (e.g. `203.0.113.10`).

---

## Step 2 — Install Docker on EC2

SSH in:

```bash
ssh -i your-key.pem ubuntu@203.0.113.10
```

Install Docker:

```bash
sudo apt-get update -y
sudo apt-get install -y ca-certificates curl git
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] \
  https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update -y
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo systemctl enable --now docker
sudo usermod -aG docker ubuntu
newgrp docker
```

Verify:

```bash
docker ps
docker compose version
```

Both `docker compose` and `docker buildx` are included in the Ubuntu Docker packages above — no separate installation needed.

---

## Step 3 — Clone and configure environment files

```bash
git clone https://github.com/<your-org>/<your-repo>.git ~/sandbox
cd ~/sandbox
```

### 3a. Root compose env

```bash
cp .env.production.example .env.production
nano .env.production
```

Set (replace `203.0.113.10` with your Elastic IP or domain):

```env
OPENSANDBOX_SESSION_EIP=203.0.113.10
VSCODE_IMAGE=sandbox-registry.cn-zhangjiakou.cr.aliyuncs.com/opensandbox/vscode:latest
POSTGRES_USER=postgres
POSTGRES_PASSWORD=<strong-password>
POSTGRES_DB=opensandbox
NEXT_PUBLIC_API_URL=http://203.0.113.10
NEXT_PUBLIC_WS_URL=ws://203.0.113.10
HTTP_PORT=80
```

Use `https://` and `wss://` after you enable TLS (Step 6).

### 3b. Backend env

```bash
cp backend/.env.production.example backend/.env.production
nano backend/.env.production
```

Set (replace `203.0.113.10` and `<strong-password>`):

```env
OPENSANDBOX_URL=http://opensandbox:8080
OPENSANDBOX_SESSION_HOST=203.0.113.10
DATABASE_URL=postgresql+asyncpg://postgres:<strong-password>@postgres:5432/opensandbox
REDIS_URL=redis://redis:6379
CORS_ORIGINS=http://203.0.113.10
VSCODE_IMAGE=sandbox-registry.cn-zhangjiakou.cr.aliyuncs.com/opensandbox/vscode:latest
SECRET_KEY=$(openssl rand -hex 32)
SANDBOX_ANTHROPIC_BASE_URL=http://<YOUR_PUBLIC_IP_OR_DOMAIN>/api/llmgw
```

Generate `SECRET_KEY` in one command:

```bash
echo "SECRET_KEY=$(openssl rand -hex 32)" >> backend/.env.production
```

`OPENSANDBOX_SESSION_HOST` must match `OPENSANDBOX_SESSION_EIP`.
`SANDBOX_ANTHROPIC_BASE_URL` points Claude Code (inside sandboxes) to the LLM gateway via the public IP/domain through nginx. Must match `OPENSANDBOX_SESSION_HOST`. Also add the same host to your egress policy so sandboxes can reach it when egress filtering is enabled.

### 3c. Frontend env (optional local builds)

```bash
cp frontend/.env.production.example frontend/.env.production
```

Docker Compose build uses root `.env.production` build args; this file is for reference.

---

## Step 4 — Build sandbox role images

Each user role (`ba`, `frontend_dev`, `backend_dev`, `tester`, `devops`) has its own Docker image with role-specific tools pre-installed. Build them once on the EC2 host:

```bash
cd ~/sandbox
bash docker/build-role-images.sh
```

This builds `opensandbox/vscode-claude:latest` (base) and one image per role. Takes 5–15 minutes on first run. Subsequent builds are faster (layer cache).

Verify images were created:

```bash
docker images | grep vscode-claude
```

---

## Step 5 — Pull VS Code image and start the stack

```bash
cd ~/sandbox
docker pull sandbox-registry.cn-zhangjiakou.cr.aliyuncs.com/opensandbox/vscode:latest
docker compose -f docker-compose.prod.yaml --env-file .env.production up -d --build
```

First start takes several minutes (OpenSandbox installs via `uv`, images pull).

Check status:

```bash
docker compose -f docker-compose.prod.yaml ps
docker compose -f docker-compose.prod.yaml logs -f opensandbox
```

Wait until OpenSandbox logs show the server listening on `0.0.0.0:8080`.

---

## Step 6 — Create the first admin user

The platform has no default credentials. Create the admin account via the backend CLI:

```bash
docker compose -f docker-compose.prod.yaml exec backend uv run python -c "
import asyncio
from database import init_db, AsyncSessionLocal
from models.user import User
from auth import hash_password
import uuid

async def create_admin():
    await init_db()
    async with AsyncSessionLocal() as db:
        user = User(
            id=str(uuid.uuid4()),
            email='admin@example.com',
            hashed_password=hash_password('change-me'),
            role='admin',
        )
        db.add(user)
        await db.commit()
    print('Admin created: admin@example.com')

asyncio.run(create_admin())
"
```

Change `admin@example.com` and `change-me` to your real credentials before running.

---

## Step 7 — Verify

1. **Health:** `curl http://203.0.113.10/healthz` → `{"status":"ok"}`
2. **Dashboard:** open `http://203.0.113.10` in a browser → log in with the admin credentials you just created
3. **Spawn:** click **New session** — a new VS Code tab should open
4. **Claude CLI:** open the terminal inside the session, type `claude` — it should connect through the LLM gateway

If spawn fails, check:

```bash
docker compose -f docker-compose.prod.yaml logs backend
docker compose -f docker-compose.prod.yaml logs opensandbox
```

---

## Step 8 — Fix CORS (HTTP now)

The dashboard and API must use the **same protocol** (both `http` or both `https`).

The frontend uses **same-origin** requests when `NEXT_PUBLIC_API_URL` and `NEXT_PUBLIC_WS_URL` are **empty** in `.env.production` (recommended). Then opening `http://18.141.116.75` calls `http://18.141.116.75/api/...` automatically.

**Root `.env.production`:**

```env
NEXT_PUBLIC_API_URL=
NEXT_PUBLIC_WS_URL=
```

**`backend/.env.production`:**

```env
CORS_ORIGINS=http://18.141.116.75
OPENSANDBOX_SESSION_HOST=18.141.116.75
```

Rebuild and redeploy:

```bash
git pull   # get latest frontend (origin.ts)
sudo docker compose -f docker-compose.prod.yaml --env-file .env.production up -d --build frontend
sudo docker compose -f docker-compose.prod.yaml --env-file .env.production up -d --force-recreate backend nginx
```

Hard-refresh the browser (Ctrl+Shift+R).

---

## Step 9 — HTTPS with free Let's Encrypt

Let's Encrypt does **not** issue certificates for a bare IP address. You need a **domain name** (e.g. `sandbox.example.com`) with an **A record** pointing to your EC2 public IP.

### 7a. DNS

| Type | Name | Value |
|------|------|--------|
| A | `sandbox` (or `@`) | `18.141.116.75` |

Wait until `dig sandbox.example.com +short` returns your IP.

### 7b. Get certificate

```bash
cd ~/sandbox
chmod +x deploy/setup-https.sh
sudo ./deploy/setup-https.sh sandbox.example.com
```

This stops nginx briefly and runs `certbot certonly --standalone`.

### 7c. Enable HTTPS in Docker nginx

Edit `docker-compose.prod.yaml` **nginx** service:

```yaml
  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - /etc/letsencrypt:/etc/letsencrypt:ro
      - /var/www/certbot:/var/www/certbot:ro
      - ./deploy/nginx-ssl.conf:/etc/nginx/conf.d/default.conf:ro   # after sed below
```

Replace `YOUR_DOMAIN` in the SSL config:

```bash
sed "s/YOUR_DOMAIN/sandbox.example.com/g" deploy/nginx-ssl.conf > deploy/nginx-active.conf
```

Point the volume at `deploy/nginx-active.conf` instead of `nginx-ssl.conf`.

### 7d. Update environment for HTTPS

**Root `.env.production`:**

```env
OPENSANDBOX_SESSION_EIP=sandbox.example.com
NEXT_PUBLIC_API_URL=
NEXT_PUBLIC_WS_URL=
```

**`backend/.env.production`:**

```env
OPENSANDBOX_SESSION_HOST=sandbox.example.com
CORS_ORIGINS=https://sandbox.example.com
```

### 7e. Redeploy

```bash
sudo docker compose -f docker-compose.prod.yaml --env-file .env.production up -d --force-recreate opensandbox
sudo docker compose -f docker-compose.prod.yaml --env-file .env.production up -d --build frontend
sudo docker compose -f docker-compose.prod.yaml --env-file .env.production up -d nginx
```

Open **`https://sandbox.example.com`**.

### 7f. Renew certificates (every ~90 days)

```bash
sudo certbot renew --dry-run
```

Add a cron job: `0 3 * * * certbot renew --quiet && docker compose -f /home/ec2-user/sandbox/docker-compose.prod.yaml --env-file /home/ec2-user/sandbox/.env.production restart nginx`

---

## Step 10 — Egress control (optional demo / production hardening)

OpenSandbox can **block all outbound traffic by default** and allow only listed domains (FQDN allowlist). This requires:

1. Docker **`network_mode = bridge`** (not `opensandbox-sandbox`)
2. **`[egress]`** configured on the OpenSandbox server
3. **`networkPolicy`** on each sandbox create (Flezi reads a JSON file)

### 8a. Enable on EC2

SSH to the instance, `cd ~/sandbox`, `git pull`, then edit **`.env.production`**:

```env
OPENSANDBOX_DOCKER_NETWORK=bridge
OPENSANDBOX_EGRESS_ENABLED=1
OPENSANDBOX_EGRESS_IMAGE=sandbox-registry.cn-zhangjiakou.cr.aliyuncs.com/opensandbox/egress:latest
OPENSANDBOX_EGRESS_MODE=dns+nft
```

Edit **`backend/.env.production`**:

```env
SANDBOX_NETWORK_POLICY_PATH=/deploy/network-policy.demo.json
```

Use `deploy/egress-policy.example.json` for marketplace-focused rules (copy or point the path at it).

Pull images and redeploy:

```bash
sudo docker pull sandbox-registry.cn-zhangjiakou.cr.aliyuncs.com/opensandbox/egress:latest
sudo docker compose -f docker-compose.prod.yaml --env-file .env.production up -d --build opensandbox backend
```

Confirm OpenSandbox started with egress (logs should show `[egress]`):

```bash
sudo docker compose -f docker-compose.prod.yaml logs opensandbox 2>&1 | tail -30
```

### 8b. Demo in a VS Code session

1. Open the dashboard → start a **new** session (old sessions have no egress sidecar).
2. In the integrated terminal:

```bash
curl -sv --max-time 10 https://httpbin.org/get    # allowed (demo policy)
curl -sv --max-time 10 https://example.com        # blocked (default deny)
```

3. **Terminal output** shows success vs `Could not resolve host` / timeout — good for live demos.
4. **Flezi Activity log** does not show these curls; egress audit is on the host:

```bash
sudo docker ps --format '{{.Names}}' | grep egress
sudo docker logs "$(sudo docker ps -q -f name=sandbox-egress)" 2>&1 | tail -40
```

### 8c. Customize allowlist

Edit `deploy/network-policy.demo.json` (or your copy), then restart backend only if the path unchanged — **new sessions** pick up the file at create time.

To disable egress and return to the custom sandbox network:

```env
OPENSANDBOX_EGRESS_ENABLED=0
OPENSANDBOX_DOCKER_NETWORK=opensandbox-sandbox
```

Remove or comment `SANDBOX_NETWORK_POLICY_PATH` in `backend/.env.production`, recreate opensandbox.

### 8d. Tradeoffs

| With egress | Without egress (default) |
|-------------|---------------------------|
| `bridge` network + sidecar | `opensandbox-sandbox` network |
| Default-deny outbound DNS | Full outbound internet from sandbox |
| Extra memory per session (sidecar) | Simpler, current production path |

Session URLs still use **`OPENSANDBOX_SESSION_EIP`** and high ports on the EC2 host; security group **32768–61000** remains required.

---

## Step 11 — Operations

| Task | Command |
|------|---------|
| View logs | `docker compose -f docker-compose.prod.yaml logs -f` |
| Restart | `docker compose -f docker-compose.prod.yaml restart` |
| Update app | `git pull && docker compose -f docker-compose.prod.yaml --env-file .env.production up -d --build` |
| Stop | `docker compose -f docker-compose.prod.yaml down` |

**Disk:** prune unused images periodically: `docker system prune -af`

**Memory:** `t3.micro` (1 GiB) supports only a few concurrent VS Code sandboxes. Upgrade to `t3.small` if needed.

---

## Local development (unchanged workflow)

```bash
docker compose up -d          # postgres, redis, opensandbox
cd backend && uvicorn main:app --reload --port 8000
cd frontend && npm run dev
```

Use `backend/.env` and `frontend/.env.local` (see `backend/.env.example`).

---

## File reference

| File | Purpose |
|------|---------|
| `.env.production.example` | Root compose variables (copy → `.env.production`) |
| `backend/.env.production.example` | Backend (copy → `backend/.env.production`) |
| `frontend/.env.production.example` | Frontend build URLs |
| `docker-compose.prod.yaml` | Production stack |
| `deploy/nginx.conf` | Reverse proxy (HTTP) |
| `deploy/nginx-ssl.conf` | Reverse proxy (HTTPS + Let's Encrypt) |
| `deploy/setup-https.sh` | Certbot helper script |
| `frontend/lib/origin.ts` | Same-origin API/WebSocket URLs |
| `deploy/opensandbox-entrypoint.sh` | OpenSandbox server bootstrap |
| `deploy/network-policy.demo.json` | Demo egress allowlist (httpbin + marketplace) |
| `deploy/egress-policy.example.json` | Marketplace-oriented allowlist template |

---

## Security checklist

- [ ] Do not commit `.env.production` or `backend/.env.production`
- [ ] Restrict SSH (port 22) to your IP
- [ ] Use strong `POSTGRES_PASSWORD`
- [ ] Enable HTTPS for production
- [ ] OpenSandbox port 8080 is **not** exposed publicly (only internal Docker network)
- [ ] Review security group high-port range; restrict source IPs if possible
