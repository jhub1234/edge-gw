#!/bin/bash
# NZ_AGENT_VARIANT=v1 → 老面板（-s/-p 参数）
# NZ_AGENT_VARIANT=v2（默认）→ 新面板（配置文件，原生支持 NZ_* 环境变量）
if [ "${NZ_AGENT_VARIANT}" = "v1" ]; then
  echo "[nezha] using v1 agent (-s/-p mode)"
  exec /usr/local/bin/nezha-agent-v1 -s "$NZ_SERVER" -p "$NZ_CLIENT_SECRET"
fi

echo "[nezha] using v2 agent (config file mode)"
exec /usr/local/bin/nezha-agent-v2 -c /opt/edge-gw/nezha-config.yml
