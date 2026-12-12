#!/bin/bash
# nezha-agent 2.x 已取消 -s/-p 参数，改为读取配置文件；
# 但它内置支持 NZ_ 前缀环境变量（NZ_SERVER / NZ_CLIENT_SECRET），
# 因此这里直接无参启动即可。
exec /usr/local/bin/nezha-agent -c /opt/edge-gw/nezha-config.yml
