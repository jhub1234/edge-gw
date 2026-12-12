#!/bin/bash
set -e

# 校验必要环境变量
missing=0
for v in CF_TUNNEL_TOKEN NZ_SERVER NZ_CLIENT_SECRET; do
  if [ -z "${!v}" ]; then
    echo "[entrypoint] ERROR: required env $v is not set" >&2
    missing=1
  fi
done
if [ "$missing" -ne 0 ]; then
  exit 1
fi

export WEB_PORT="${WEB_PORT:-8001}"
export NZ_AGENT_EXTRA="${NZ_AGENT_EXTRA:-}"

echo "[entrypoint] booting edge-gw"
echo "[entrypoint] NZ_SERVER=${NZ_SERVER}  WEB_PORT=${WEB_PORT}"

exec supervisord -c /etc/supervisord.conf
