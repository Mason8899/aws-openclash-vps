#!/bin/bash
# Render configs from /opt/proxy/.env, (re)start the stack, regenerate the
# OpenClash subscription, and print the subscription URL.
set -e
cd "$(dirname "$0")"

ENV_FILE=/opt/proxy/.env
if [ ! -f "$ENV_FILE" ]; then
  umask 077
  {
    echo "UUID=$(cat /proc/sys/kernel/random/uuid)"
    echo "WS_PATH=/ray-$(openssl rand -hex 4)"
    echo "SUB_TOKEN=$(openssl rand -hex 16)"
  } > "$ENV_FILE"
  echo "Created $ENV_FILE"
fi
# shellcheck disable=SC1090
. "$ENV_FILE"

mkdir -p runtime "subs/$SUB_TOKEN"
sed -e "s|__UUID__|$UUID|g" -e "s|__WS_PATH__|$WS_PATH|g" \
  config.json.template > runtime/config.json
  sed -e "s|__WS_PATH__|$WS_PATH|g" \
    nginx.conf.template > runtime/nginx.conf
sed -e "s|__UUID__|$UUID|g" -e "s|__WS_PATH__|$WS_PATH|g" \
  openclash.yaml.template > "subs/$SUB_TOKEN/openclash.yaml"
  # nginx workers run as an unprivileged user; generated files must be readable
  chmod 755 subs "subs/$SUB_TOKEN"
  chmod 644 "subs/$SUB_TOKEN/openclash.yaml"

if docker compose version > /dev/null 2>&1; then
  docker compose up -d
else
  docker-compose up -d
fi

echo "SUBSCRIPTION_URL=https://aws.mason888899.cc.cd/subs/$SUB_TOKEN/openclash.yaml"
# Monthly egress quota guard: vnstat accounting + a systemd timer that stops
# the proxy at 95 GB TX per calendar month and resumes it on the 1st.
if ! command -v vnstat > /dev/null 2>&1; then
  apt-get update -y
  DEBIAN_FRONTEND=noninteractive apt-get install -y vnstat
fi
systemctl enable --now vnstat || true

cat > /etc/systemd/system/aws-vps-quota.service <<'EOF'
[Unit]
Description=Monthly egress quota check for the proxy
After=docker.service vnstat.service

[Service]
Type=oneshot
ExecStart=/bin/bash /opt/proxy/app/quota-check.sh
EOF

cat > /etc/systemd/system/aws-vps-quota.timer <<'EOF'
[Unit]
Description=Run the egress quota check every 30 minutes

[Timer]
OnBootSec=3min
OnUnitActiveSec=30min
AccuracySec=1min

[Install]
WantedBy=timers.target
EOF

systemctl daemon-reload
systemctl enable --now aws-vps-quota.timer || true
