#!/bin/bash
# Monthly egress quota guard.
# When this calendar month's transmitted bytes on the default interface reach
# LIMIT_BYTES, stop the xray container (the proxy) for the rest of the month.
# When a new month starts (TX counter back under the limit), start it again.
# nginx keeps running, so the subscription URL and decoy page stay alive.
LIMIT_BYTES=95000000000
STATE_FILE=/opt/proxy/quota-tripped

IFACE=$(ip route show default 2>/dev/null | awk '{print $5; exit}')
[ -z "$IFACE" ] && exit 0

TX=$(vnstat -i "$IFACE" --json m 2>/dev/null | python3 -c "
import json, sys, datetime
try:
    d = json.load(sys.stdin)
    now = datetime.datetime.now(datetime.timezone.utc)
    tx = 0
    for iface in d.get('interfaces', []):
        for m in iface.get('traffic', {}).get('month', []):
            dt = m.get('date', {})
            if dt.get('year') == now.year and dt.get('month') == now.month:
                tx = m.get('tx', 0)
    print(tx)
except Exception:
    print(0)
")
[ -z "$TX" ] && TX=0

if [ "$TX" -ge "$LIMIT_BYTES" ]; then
  if [ ! -f "$STATE_FILE" ]; then
    date -u +"%Y-%m tx=$TX" > "$STATE_FILE"
    docker stop xray || true
    echo "QUOTA_TRIPPED tx=$TX limit=$LIMIT_BYTES"
  fi
else
  if [ -f "$STATE_FILE" ]; then
    rm -f "$STATE_FILE"
    docker start xray || true
    echo "QUOTA_RESET tx=$TX"
  fi
fi
