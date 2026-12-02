#!/bin/bash
# Pull the repo; if HEAD changed, redeploy. Run by a systemd timer.
set -e
cd "$(dirname "$0")"
BEFORE=$(git rev-parse HEAD)
git pull --ff-only --quiet
AFTER=$(git rev-parse HEAD)
if [ "$BEFORE" != "$AFTER" ]; then
  echo "Updated $BEFORE -> $AFTER, redeploying"
  bash deploy.sh
fi
