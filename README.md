# aws-openclash-vps

Free-tier AWS EC2 (t3.micro, us-east-2) running Xray (VLESS + WebSocket + TLS)
behind Cloudflare, with a generated OpenClash (Mihomo) subscription.

## Layout

- `docker-compose.yml` — xray + nginx (subscription file server / decoy site)
- `config.json.template` — Xray config with `__UUID__` / `__WS_PATH__` placeholders
- `openclash.yaml.template` — subscription template with placeholders
- `deploy.sh` — renders configs from `/opt/proxy/.env`, (re)starts the stack,
  regenerates the subscription, prints the subscription URL
- `auto-deploy.sh` — `git pull` and re-run `deploy.sh` when the repo changed
- `install.sh` — first-time setup on the server (env, systemd auto-deploy timer)

Secrets (UUID, paths, subscription token) live only in `/opt/proxy/.env` on the
server and are never committed. TLS certificates live in `/opt/proxy/*.pem` on
the server and are never committed.

## First install (on the server)

```bash
sudo mkdir -p /opt/proxy
sudo git clone <this-repo-url> /opt/proxy/app
sudo bash /opt/proxy/app/install.sh
```

## Updates

Push to this repo; the server checks every 5 minutes and redeploys itself.
Manual redeploy: `sudo bash /opt/proxy/app/deploy.sh`
