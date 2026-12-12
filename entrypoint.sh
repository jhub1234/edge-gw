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
# 固定 Agent UUID：否则每次重启都会生成新 UUID，面板会多出一台新机器、老机器变离线
export NZ_UUID="${NZ_UUID:-3f8c2b91-5d47-4a6e-8b13-9c2e7f4d5a60}"
export VMESS_UUID="${VMESS_UUID:-b7e3c1f2-8a4d-4c6e-9f11-3d5a7c2b8e64}"
export VMESS_PATH="${VMESS_PATH:-/vmess}"
export VMESS_HOST="${VMESS_HOST:-producthu.liubo.cyou}"

# nezha-agent 2.x 只接受配置文件，这里按 env 生成
# debug: true 才会把 nezha 自身日志打到 stdout，便于排查连接问题
cat > /opt/edge-gw/nezha-config.yml <<EOF
server: "${NZ_SERVER}"
client_secret: "${NZ_CLIENT_SECRET}"
uuid: "${NZ_UUID}"
debug: true
disable_auto_update: true
disable_force_update: true
skip_connection_count: true
skip_procs_count: true
disable_send_query: true
report_delay: 3
tls: false
EOF

# Xray：VMess over WebSocket（供 Cloudflare 隧道转发）
cat > /opt/edge-gw/xray-config.json <<EOF
{
  "log": { "loglevel": "warning" },
  "inbounds": [
    {
      "listen": "0.0.0.0",
      "port": ${WEB_PORT},
      "protocol": "vmess",
      "settings": {
        "clients": [ { "id": "${VMESS_UUID}", "alterId": 0 } ]
      },
      "streamSettings": {
        "network": "ws",
        "security": "none",
        "wsSettings": { "path": "${VMESS_PATH}" }
      }
    }
  ],
  "outbounds": [
    { "protocol": "freedom", "tag": "direct" },
    { "protocol": "blackhole", "tag": "blocked" }
  ]
}
EOF

LINK_JSON=$(printf '{"v":"2","ps":"CF-edge-gw","add":"%s","port":"443","id":"%s","aid":"0","scy":"auto","net":"ws","type":"none","host":"%s","path":"%s","tls":"tls","sni":"%s"}' \
  "${VMESS_HOST}" "${VMESS_UUID}" "${VMESS_HOST}" "${VMESS_PATH}" "${VMESS_HOST}")

echo "[entrypoint] booting edge-gw (VMess/WS)"
echo "[entrypoint] NZ_SERVER=${NZ_SERVER}  WEB_PORT=${WEB_PORT}  NZ_UUID=${NZ_UUID}"
echo "[entrypoint] VMESS host=${VMESS_HOST} path=${VMESS_PATH} uuid=${VMESS_UUID}"
echo "[entrypoint] VMESS_LINK=vmess://$(printf '%s' "$LINK_JSON" | base64 -w0)"

exec supervisord -c /etc/supervisord.conf
