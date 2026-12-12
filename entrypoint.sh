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

# nezha-agent 2.x 只接受配置文件，这里按 env 生成
# debug: true 才会把 nezha 自身日志打到 stdout，便于排查连接问题
cat > /opt/edge-gw/nezha-config.yml <<EOF
server: "${NZ_SERVER}"
client_secret: "${NZ_CLIENT_SECRET}"
debug: true
disable_auto_update: true
disable_force_update: true
tls: false
EOF

echo "[entrypoint] booting edge-gw"
echo "[entrypoint] NZ_SERVER=${NZ_SERVER}  WEB_PORT=${WEB_PORT}"

# 诊断：测试到面板的 HTTP/2 (h2c) 是否可用（gRPC 依赖它）
hostport="${NZ_SERVER#http://}"
hostport="${hostport#https://}"
echo "[diag] h2c test -> http://${hostport}/"
curl -s -o /dev/null -w "[diag] http_version=%{http_version} code=%{http_code}\n" \
  --http2-prior-knowledge --max-time 10 "http://${hostport}/" 2>/dev/null || echo "[diag] h2c request failed"
echo "[diag] tcp test -> ${hostport}"
(echo > /dev/tcp/${hostport%%:*}/${hostport##*:}) 2>/dev/null && echo "[diag] tcp ok" || echo "[diag] tcp fail"

exec supervisord -c /etc/supervisord.conf
