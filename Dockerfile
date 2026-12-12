FROM alpine:3.19

RUN apk add --no-cache bash python3 supervisor curl unzip ca-certificates tzdata \
    && cp /usr/share/zoneinfo/Asia/Shanghai /etc/localtime \
    && echo "Asia/Shanghai" > /etc/timezone

# cloudflared
RUN curl -fsSL -o /usr/local/bin/cloudflared \
      https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 \
    && chmod +x /usr/local/bin/cloudflared

# nezha-agent
RUN curl -fsSL -o /tmp/nezha.zip \
      https://github.com/nezhahq/agent/releases/latest/download/nezha-agent_linux_amd64.zip \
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
