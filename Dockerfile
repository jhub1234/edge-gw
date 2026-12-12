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

# nezha-agent（按架构下载对应压缩包）
RUN curl -fsSL -o /tmp/nezha.zip \
      "https://github.com/nezhahq/agent/releases/latest/download/nezha-agent_linux_${TARGETARCH}.zip" \
    && unzip -o /tmp/nezha.zip -d /usr/local/bin/ \
    && chmod +x /usr/local/bin/nezha-agent \
    && rm -f /tmp/nezha.zip

RUN mkdir -p /web /opt/edge-gw

COPY web/index.html /web/index.html
COPY supervisord.conf /etc/supervisord.conf
COPY entrypoint.sh /entrypoint.sh
COPY run-web.sh /opt/edge-gw/run-web.sh
COPY run-cloudflared.sh /opt/edge-gw/run-cloudflared.sh
COPY run-nezha.sh /opt/edge-gw/run-nezha.sh

RUN chmod +x /entrypoint.sh /opt/edge-gw/*.sh

ENV WEB_PORT=8001 \
    TZ=Asia/Shanghai

EXPOSE 8001

CMD ["/entrypoint.sh"]
