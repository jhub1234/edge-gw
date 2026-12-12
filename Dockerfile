FROM alpine:3.19

# buildx 会按目标平台自动注入 TARGETARCH（amd64 / arm64）
ARG TARGETARCH

RUN apk add --no-cache bash python3 supervisor curl unzip ca-certificates tzdata \
    && cp /usr/share/zoneinfo/Asia/Shanghai /etc/localtime \
    && echo "Asia/Shanghai" > /etc/timezone

# cloudflared（按架构下载对应二进制）
RUN curl -fsSL -o /usr/local/bin/cloudflared \
      "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${TARGETARCH}" \
    && chmod +x /usr/local/bin/cloudflared

# nezha-agent v2（最新，配置文件方式）
RUN curl -fsSL -o /tmp/nezha2.zip \
      "https://github.com/nezhahq/agent/releases/latest/download/nezha-agent_linux_${TARGETARCH}.zip" \
    && unzip -o /tmp/nezha2.zip -d /tmp/n2/ \
    && mv /tmp/n2/nezha-agent /usr/local/bin/nezha-agent-v2 \
    && chmod +x /usr/local/bin/nezha-agent-v2 \
    && rm -rf /tmp/nezha2.zip /tmp/n2

# nezha-agent v1（兼容老面板，-s/-p 参数方式）
RUN curl -fsSL -o /tmp/nezha1.zip \
      "https://github.com/nezhahq/agent/releases/download/v1.15.0/nezha-agent_linux_${TARGETARCH}.zip" \
    && unzip -o /tmp/nezha1.zip -d /tmp/n1/ \
    && mv /tmp/n1/nezha-agent /usr/local/bin/nezha-agent-v1 \
    && chmod +x /usr/local/bin/nezha-agent-v1 \
    && rm -rf /tmp/nezha1.zip /tmp/n1

# Xray-core（VMess 代理内核，按架构选择对应包）
RUN case "${TARGETARCH}" in \
        amd64) XZIP="Xray-linux-64.zip" ;; \
        arm64) XZIP="Xray-linux-arm64-v8a.zip" ;; \
        *)     XZIP="Xray-linux-64.zip" ;; \
    esac \
    && curl -fsSL -o /tmp/xray.zip \
        "https://github.com/XTLS/Xray-core/releases/latest/download/${XZIP}" \
    && unzip -o /tmp/xray.zip xray -d /usr/local/bin/ \
    && chmod +x /usr/local/bin/xray \
    && rm -f /tmp/xray.zip

RUN mkdir -p /web /opt/edge-gw

COPY web/index.html /web/index.html
COPY supervisord.conf /etc/supervisord.conf
COPY entrypoint.sh /entrypoint.sh
COPY run-cloudflared.sh /opt/edge-gw/run-cloudflared.sh
COPY run-nezha.sh /opt/edge-gw/run-nezha.sh

RUN chmod +x /entrypoint.sh /opt/edge-gw/*.sh

ENV WEB_PORT=8001 \
    TZ=Asia/Shanghai

EXPOSE 8001

CMD ["/entrypoint.sh"]
