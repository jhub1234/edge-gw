#!/bin/sh
set -eu

export WEB_PORT="${WEB_PORT:-8001}"
export NZ_AGENT_EXTRA="${NZ_AGENT_EXTRA:-}"
export TZ="${TZ:-Asia/Shanghai}"

# validate required env
: "${CF_TUNNEL_TOKEN:?[edge-gw] CF_TUNNEL_TOKEN is required}"
: "${NZ_SERVER:?[edge-gw] NZ_SERVER is required}"
: "${NZ_CLIENT_SECRET:?[edge-gw] NZ_CLIENT_SECRET is required}"

# install runtime deps (alpine)
apk add --no-cache python3 curl unzip ca-certificates tzdata >/dev/null 2>&1 || true
cp /usr/share/zoneinfo/Asia/Shanghai /etc/localtime 2>/dev/null || true

mkdir -p /web /usr/local/bin

# cloudflared
curl -fsSL -o /usr/local/bin/cloudflared \
  https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64
chmod +x /usr/local/bin/cloudflared

# nezha-agent
curl -fsSL -o /tmp/n.zip \
  https://github.com/nezhahq/agent/releases/latest/download/nezha-agent_linux_amd64.zip
unzip -o /tmp/n.zip -d /usr/local/bin/ >/dev/null
chmod +x /usr/local/bin/nezha-agent
rm -f /tmp/n.zip

cat > /web/index.html <<'HTML'
<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>edge-gw is running</title>
<style>
body{font-family:system-ui,-apple-system,"Segoe UI",sans-serif;background:#0f172a;color:#e2e8f0;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0}
.card{background:#1e293b;border:1px solid #334155;border-radius:12px;padding:2rem 2.5rem;max-width:480px;box-shadow:0 10px 30px rgba(0,0,0,.4)}
h1{margin:0 0 .5rem;font-size:1.4rem;color:#38bdf8}
.dot{display:inline-block;width:10px;height:10px;border-radius:50%;background:#22c55e;margin-right:.5rem;animation:p 1.5s infinite}
@keyframes p{0%,100%{opacity:1}50%{opacity:.3}}
code{background:#0f172a;padding:.1rem .35rem;border-radius:4px;font-size:.85rem}
p{line-height:1.6;color:#cbd5e1}
.meta{font-size:.8rem;color:#64748b;margin-top:1.2rem}
</style>
</head>
<body><div class="card">
<h1><span class="dot"></span>edge-gw 运行中</h1>
<p>容器已成功启动并通过 Cloudflare Tunnel 暴露。</p>
<p>探针 (nezha-agent) 正在上报到 <code>NZ_SERVER</code>。</p>
<p class="meta">served by python http.server · edge-gw</p>
</div></body></html>
HTML

echo "[edge-gw] booting; NZ_SERVER=$NZ_SERVER WEB_PORT=$WEB_PORT"

# web server (tunnel origin), autorestart
( while true; do python3 -m http.server "$WEB_PORT" --directory /web; echo "[edge-gw] web exited, restart in 2s"; sleep 2; done ) &

# cloudflared tunnel, autorestart
( while true; do /usr/local/bin/cloudflared tunnel --no-autoupdate run --token "$CF_TUNNEL_TOKEN"; echo "[edge-gw] cloudflared exited, restart in 3s"; sleep 3; done ) &

# nezha-agent probe, autorestart
( while true; do /usr/local/bin/nezha-agent -s "$NZ_SERVER" -p "$NZ_CLIENT_SECRET" $NZ_AGENT_EXTRA; echo "[edge-gw] nezha exited, restart in 3s"; sleep 3; done ) &

wait
