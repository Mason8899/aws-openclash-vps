#!/bin/bash
# First-time setup on the server. Run as root from the cloned repo directory.
set -e
cd "$(dirname "$0")"

# Secrets + first render + stack start
bash deploy.sh

# Auto-deploy on git push: systemd timer, every 5 minutes
cat > /etc/systemd/system/aws-vps-autodeploy.service <<'EOF'
[Unit]
Description=Pull aws-openclash-vps repo and redeploy on change
After=network-online.target docker.service

[Service]
Type=oneshot
ExecStart=/bin/bash /opt/proxy/app/auto-deploy.sh
EOF

cat > /etc/systemd/system/aws-vps-autodeploy.timer <<'EOF'
[Unit]
Description=Check for aws-openclash-vps updates every 5 minutes

[Timer]
OnBootSec=2min
OnUnitActiveSec=5min
AccuracySec=30s

[Install]
WantedBy=timers.target
EOF

systemctl daemon-reload
systemctl enable --now aws-vps-autodeploy.timer
echo "INSTALL_OK"
